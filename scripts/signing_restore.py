#!/usr/bin/env python3
"""Validate a decrypted owner-supplied archive, then atomically restore signing."""
import hashlib
import os
from pathlib import Path, PurePosixPath
import shutil
import subprocess
import sys
import tarfile
import tempfile

ROOT = Path(__file__).resolve().parents[1]
CERTIFICATE_SHA256 = '9dee4eadb1e78caace5da248c96885d4644557519b77d26a5c13703f91efaaac'
NAMES = {'yixia-release.jks', 'release.properties'}


def restore(archive, destination, expected_certificate=CERTIFICATE_SHA256):
    destination = Path(destination)
    if destination.exists():
        raise ValueError('Destination already exists')
    if Path(archive).stat().st_size > 4 * 1024 * 1024:
        raise ValueError('Archive too large')
    files = {}
    with tarfile.open(archive, 'r:gz') as source:
        for member in source:
            parts = PurePosixPath(member.name)
            if parts.is_absolute() or '..' in parts.parts or '\\' in member.name:
                raise ValueError('Unsafe member path')
            if member.isdir():
                continue
            if not member.isfile() or parts.name not in NAMES or parts.name in files:
                raise ValueError('Unexpected archive member')
            if member.size > 2 * 1024 * 1024:
                raise ValueError('Member too large')
            files[parts.name] = source.extractfile(member).read()
    if set(files) != NAMES:
        raise ValueError('Missing signing material')
    values = {}
    for line in files['release.properties'].decode().splitlines():
        if line.strip() and not line.lstrip().startswith('#') and '=' in line:
            key, value = line.split('=', 1)
            values[key.strip()] = value.strip()
    if any(not values.get(key) for key in ['keyAlias', 'storePassword', 'keyPassword']):
        raise ValueError('Incomplete signing configuration')
    destination.parent.mkdir(parents=True, exist_ok=True)
    temporary = Path(tempfile.mkdtemp(prefix='signing-validated-', dir=destination.parent))
    try:
        key_file = temporary / 'yixia-release.jks'
        key_file.write_bytes(files['yixia-release.jks'])
        key_file.chmod(0o600)
        env = dict(os.environ, YIXIA_RESTORE_STORE_PASSWORD=values['storePassword'])
        result = subprocess.run([
            'keytool', '-exportcert', '-keystore', str(key_file), '-alias', values['keyAlias'],
            '-storepass:env', 'YIXIA_RESTORE_STORE_PASSWORD',
        ], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        if result.returncode or hashlib.sha256(result.stdout).hexdigest() != expected_certificate:
            raise ValueError('Signing certificate does not match the reviewed release')
        values['storeFile'] = str((destination / 'yixia-release.jks').resolve())
        properties = temporary / 'release.properties'
        properties.write_text(''.join(f'{key}={values[key]}\n' for key in [
            'storeFile', 'keyAlias', 'storePassword', 'keyPassword',
        ]))
        properties.chmod(0o600)
        temporary.rename(destination)
    finally:
        if temporary.exists():
            shutil.rmtree(temporary)


if __name__ == '__main__':
    try:
        restore(sys.argv[1], ROOT / '.local/signing')
    except Exception:
        raise SystemExit('Signing restore failed validation; secrets and tool output suppressed. Existing signing material was not replaced.')
    print('Signing restored; certificate verified; paths rewritten for this checkout. Keep .local/signing private.')
