#!/usr/bin/env python3
"""Fail on unreviewed Dart literals, missing ARB keys and native inline copy.

Only the stdlib is used. The narrow literal ledger records protocol/data values,
not a baseline of UI copy; new occurrences require an explicit reason/review.
"""
from collections import Counter
import json
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]


def dart_literals(source):
    """Yield (offset, exact source) including strings inside ${expressions}."""
    found = []
    size = len(source)

    def scan(pos, expression=False):
        depth = 1
        while pos < size:
            if source.startswith('//', pos):
                end = source.find('\n', pos)
                pos = size if end < 0 else end + 1
            elif source.startswith('/*', pos):
                nesting = 1
                pos += 2
                while pos < size and nesting:
                    if source.startswith('/*', pos):
                        nesting += 1
                        pos += 2
                    elif source.startswith('*/', pos):
                        nesting -= 1
                        pos += 2
                    else:
                        pos += 1
            elif source[pos] in "'\"" or (
                source[pos] == 'r' and pos + 1 < size and source[pos + 1] in "'\""
                and (pos == 0 or not (source[pos - 1].isalnum() or source[pos - 1] == '_'))
            ):
                start = pos
                raw = source[pos] == 'r'
                pos += int(raw)
                quote = source[pos] * (3 if source.startswith(source[pos] * 3, pos) else 1)
                pos += len(quote)
                while pos < size:
                    if source.startswith(quote, pos):
                        pos += len(quote)
                        break
                    if not raw and source[pos] == '\\':
                        pos += 2
                    elif not raw and source.startswith('${', pos):
                        pos = scan(pos + 2, True)
                    else:
                        pos += 1
                found.append((start, source[start:pos]))
            elif expression and source[pos] == '{':
                depth += 1
                pos += 1
            elif expression and source[pos] == '}':
                depth -= 1
                pos += 1
                if not depth:
                    return pos
            else:
                pos += 1
        return pos

    scan(0)
    return sorted(found)


def checked_literals(source):
    for offset, literal in dart_literals(source):
        # Import/export/part URIs and empty/punctuation-only strings are syntax.
        line = source[source.rfind('\n', 0, offset) + 1:offset]
        if re.match(r'^\s*(?:import|export|part)\s', line):
            continue
        if any(c.isalnum() for c in literal):
            yield offset, literal


def check_arbs(directory):
    errors = []
    paths = sorted(directory.glob('*.arb'))
    template = json.loads((directory / 'app_zh.arb').read_text())
    keys = {k for k in template if not k.startswith('@')}
    for path in paths:
        data = json.loads(path.read_text())
        actual = {k for k in data if not k.startswith('@')}
        if actual != keys:
            errors.append(f'{path.name}: ARB missing/extra keys: {sorted(keys ^ actual)}')
        for key in actual:
            placeholders = set(re.findall(r'(?<!\{)\{([a-zA-Z]\w*)\}', data[key]))
            declared = set(data.get('@' + key, {}).get('placeholders', {}))
            if placeholders != declared:
                errors.append(f'{path.name}: {key}: placeholder metadata mismatch')
            if set(template.get('@' + key, {}).get('placeholders', {})) != declared:
                errors.append(f'{path.name}: {key}: translated placeholders differ')
    return keys, errors


def check(root=ROOT):
    keys, errors = check_arbs(root / 'app/lib/l10n')
    ledger = json.loads((root / 'scripts/localization-data-literals.json').read_text())
    expected = {file: Counter({row['literal']: row['count'] for row in rows})
                for file, rows in ledger.items()}
    for file, rows in ledger.items():
        if any(not row.get('reason') for row in rows):
            errors.append(f'{file}: literal exception needs a data/protocol reason')
    for path in sorted((root / 'app/lib').rglob('*.dart')):
        if 'l10n' in path.relative_to(root / 'app/lib').parts:
            continue
        file = path.relative_to(root).as_posix()
        source = path.read_text()
        actual = Counter(literal for _, literal in checked_literals(source))
        for literal, count in (actual - expected.get(file, Counter())).items():
            offset = next(i for i, value in checked_literals(source) if value == literal)
            line = source.count('\n', 0, offset) + 1
            errors.append(f'{file}:{line}: unlocalized literal ({count} occurrence(s)): {literal}')
        for literal in expected.get(file, Counter()) - actual:
            errors.append(f'{file}: remove unused literal exception: {literal}')
        # Every typed reference must exist in ARB even if generated files are stale.
        for key in re.findall(r'\bcopy\.([A-Za-z]\w*)', source):
            if key not in keys:
                errors.append(f'{file}: missing ARB key: {key}')
    native = root / 'app/android/app/src/main'
    values = ET.parse(native / 'res/values/strings.xml').getroot()
    native_keys = {node.attrib['name'] for node in values.findall('string')}
    for name in ('MainActivity', 'IntegrationHost', 'YixiaAutofillService', 'CredentialHost', 'CredentialOrigin', 'CredentialWebAuthn', 'YixiaCredentialProviderService'):
        path = native / f'kotlin/com/yixia/yixia/{name}.kt'
        source = path.read_text()
        for line, text in enumerate(source.splitlines(), 1):
            if re.search(r'"[^"\n]*[\u4e00-\u9fff][^"\n]*"', text):
                errors.append(f'{name}.kt:{line}: inline Chinese copy must use strings.xml')
            if re.search(r'\.error\([^\n]*,\s*"[^"\n]+"\s*,', text):
                errors.append(f'{name}.kt:{line}: inline platform error needs Chinese resource')
            if re.search(r'\.(?:setTitle|setSubtitle|setNegativeButtonText|setContentTitle|setContentText)\("', text):
                errors.append(f'{name}.kt:{line}: inline native UI copy')
        for key in re.findall(r'\bR\.string\.(\w+)', source):
            if key not in native_keys:
                errors.append(f'{name}.kt: missing string resource: {key}')
    return errors


if __name__ == '__main__':
    problems = check()
    if problems:
        print('\n'.join(problems), file=sys.stderr)
        sys.exit(1)
    print('Localization check passed: no inline UI copy or missing ARB/resource keys.')
