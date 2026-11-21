import importlib.util
import json
from pathlib import Path
import tempfile
import unittest

spec = importlib.util.spec_from_file_location(
    'check_localization', Path(__file__).resolve().parents[1] / 'check-localization.py')
localization = importlib.util.module_from_spec(spec)
spec.loader.exec_module(localization)


class LocalizationTest(unittest.TestCase):
    def test_literals_include_chinese_english_and_nested_expressions(self):
        source = '''// Text('ignored')
import 'ignored.dart';
Text('你好'); Text("Hello"); Text('${f('nested')}'); /* 'ignored' */'''
        values = [value for _, value in localization.checked_literals(source)]
        self.assertEqual(values, ["'你好'", '"Hello"', "'${f('nested')}'", "'nested'"])

    def test_new_copy_occurrence_and_missing_key_fail(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'app/lib/l10n').mkdir(parents=True)
            (root / 'scripts').mkdir()
            (root / 'app/lib/l10n/app_zh.arb').write_text('{"commonOk":"确定"}')
            (root / 'scripts/localization-data-literals.json').write_text(json.dumps({
                'app/lib/page.dart': [{'literal': "'data'", 'count': 1, 'reason': 'data key'}]}))
            (root / 'app/lib/page.dart').write_text("Text('data'); Text('data'); Text(copy.missing);")
            native = root / 'app/android/app/src/main'
            (native / 'res/values').mkdir(parents=True)
            (native / 'res/values/strings.xml').write_text('<resources/>')
            package = native / 'kotlin/com/yixia/yixia'
            package.mkdir(parents=True)
            for name in ('MainActivity', 'IntegrationHost', 'YixiaAutofillService'):
                (package / f'{name}.kt').write_text('')
            errors = localization.check(root)
            self.assertTrue(any('unlocalized literal' in error for error in errors))
            self.assertTrue(any('missing ARB key: missing' in error for error in errors))

    def test_translation_missing_key_and_placeholder_fail(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            (root / 'app_zh.arb').write_text(json.dumps({
                'mailCount': '{count} 条', '@mailCount': {'placeholders': {'count': {'type': 'String'}}}}))
            (root / 'app_en.arb').write_text('{}')
            self.assertTrue(any('missing/extra keys' in e for e in localization.check_arbs(root)[1]))
            (root / 'app_en.arb').write_text('{"mailCount":"{wrong}"}')
            self.assertTrue(any('placeholder' in e for e in localization.check_arbs(root)[1]))
