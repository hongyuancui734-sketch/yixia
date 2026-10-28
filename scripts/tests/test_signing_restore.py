import hashlib
import io
import os
from pathlib import Path
import subprocess
import tarfile
import tempfile
import unittest

from scripts.signing_restore import restore


class SigningRestoreTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        root = Path(__file__).resolve().parents[2]
        (root / '.local').mkdir(exist_ok=True)
        cls.temporary = tempfile.TemporaryDirectory(dir=root / '.local', prefix='synthetic-signing-test-')
        cls.directory = Path(cls.temporary.name)
        key = cls.directory / 'fixture.jks'
        cls.env = dict(os.environ, YIXIA_TEST_PASSWORD='FICTIONAL-SIGNING-FIXTURE-ONLY')
        subprocess.run([
            'keytool', '-genkeypair', '-keystore', str(key), '-storetype', 'PKCS12',
            '-alias', 'fixture', '-keyalg', 'RSA', '-keysize', '2048', '-validity', '1',
            '-storepass:env', 'YIXIA_TEST_PASSWORD', '-keypass:env', 'YIXIA_TEST_PASSWORD',
            '-dname', 'CN=FICTIONAL TEST ONLY',
        ], env=cls.env, check=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        certificate = subprocess.check_output([
            'keytool', '-exportcert', '-keystore', str(key), '-alias', 'fixture',
            '-storepass:env', 'YIXIA_TEST_PASSWORD',
        ], env=cls.env, stderr=subprocess.PIPE)
        cls.fingerprint = hashlib.sha256(certificate).hexdigest()
        cls.archive = cls.directory / 'synthetic.tar.gz'
        with tarfile.open(cls.archive, 'w:gz') as target:
            target.add(key, arcname='.local/signing/yixia-release.jks')
            content = ('storeFile=/nonexistent/old/machine/key.jks\nkeyAlias=fixture\n'
                       'storePassword=FICTIONAL-SIGNING-FIXTURE-ONLY\n'
                       'keyPassword=FICTIONAL-SIGNING-FIXTURE-ONLY\n').encode()
            item = tarfile.TarInfo('.local/signing/release.properties')
            item.size = len(content)
            target.addfile(item, io.BytesIO(content))

    @classmethod
    def tearDownClass(cls):
        cls.temporary.cleanup()

    def test_restores_original_certificate_and_rewrites_checkout_path(self):
        destination = self.directory / 'relocated-checkout/.local/signing'
        restore(self.archive, destination, self.fingerprint)
        text = (destination / 'release.properties').read_text()
        self.assertIn(str((destination / 'yixia-release.jks').resolve()), text)
        self.assertNotIn('/nonexistent/old/machine', text)
        self.assertEqual((destination / 'release.properties').stat().st_mode & 0o777, 0o600)

    def test_rejects_wrong_certificate_without_creating_destination(self):
        destination = self.directory / 'wrong-certificate'
        with self.assertRaises(ValueError):
            restore(self.archive, destination, '0' * 64)
        self.assertFalse(destination.exists())

    def test_never_overwrites_existing_signing(self):
        destination = self.directory / 'existing'
        destination.mkdir()
        marker = destination / 'keep'
        marker.write_text('FICTIONAL')
        with self.assertRaises(ValueError):
            restore(self.archive, destination, self.fingerprint)
        self.assertEqual(marker.read_text(), 'FICTIONAL')

    def test_rejects_traversal_and_symlinks(self):
        for kind in ['traversal', 'symlink']:
            archive = self.directory / f'{kind}.tar.gz'
            with tarfile.open(archive, 'w:gz') as target:
                item = tarfile.TarInfo('../release.properties' if kind == 'traversal' else 'release.properties')
                if kind == 'symlink':
                    item.type = tarfile.SYMTYPE
                    item.linkname = '/etc/passwd'
                target.addfile(item)
            with self.assertRaises(ValueError):
                restore(archive, self.directory / kind, self.fingerprint)


if __name__ == '__main__':
    unittest.main()
