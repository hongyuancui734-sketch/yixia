#!/usr/bin/env python3
"""Check the shipped APK identity, version and alignment before publication."""
import os
from pathlib import Path
import re
import subprocess

root = Path(__file__).resolve().parents[1]
build_tools = Path(os.environ['ANDROID_HOME']) / 'build-tools/36.0.0'
version, build = re.search(r'^version:\s*(\S+)\+(\d+)',
                          (root / 'app/pubspec.yaml').read_text(), re.M).groups()
certificate = '9dee4eadb1e78caace5da248c96885d4644557519b77d26a5c13703f91efaaac'

for abi, offset in [('armeabi-v7a', 1000), ('arm64-v8a', 2000), ('x86_64', 4000)]:
    apk = root / f'deliver/yixia-{version}-{abi}.apk'
    signature = subprocess.check_output(
        [str(build_tools / 'apksigner'), 'verify', '--print-certs', str(apk)], text=True)
    assert f'Signer #1 certificate SHA-256 digest: {certificate}' in signature, 'Wrong release identity'
    metadata = subprocess.check_output([str(build_tools / 'aapt'), 'dump', 'badging', str(apk)], text=True)
    package, code, name = re.search(
        r"package: name='([^']+)' versionCode='(\d+)' versionName='([^']+)'", metadata).groups()
    assert package == 'com.yixia.yixia' and name == version
    assert int(code) == offset + int(build) and int(code) > offset + 10, 'Version must upgrade 1.0.0'
    subprocess.run([str(build_tools / 'zipalign'), '-c', '-P', '16', '4', str(apk)], check=True)
    print(f'PASS {abi}: package={package}, version={name}, versionCode={code}, original certificate, 16 KiB zip alignment')
