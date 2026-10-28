#!/usr/bin/env python3
"""Scan current files, Git history and shipped APKs without printing any secret."""
import os, pathlib, subprocess, sys, zipfile
root=pathlib.Path(__file__).resolve().parents[1]
needles=[]
for file in [pathlib.Path(os.environ.get('ARK_ENV_FILE', '/workspace/.secrets/ark.env')), root/'.local/signing/release.properties']:
    if not file.exists(): continue
    for line in file.read_text().splitlines():
        line=line.strip().removeprefix('export ')
        if not line or line.startswith('#') or '=' not in line: continue
        name,value=line.split('=',1)
        if name.strip().lower() == 'keyalias': continue
        value=value.strip().strip('\"\'')
        if any(word in name.upper() for word in ['KEY','TOKEN','PASSWORD','SECRET']) and len(value)>=12:
            needles.append(value.encode())
leaks=[]
def check(data,label):
    if any(secret in data for secret in needles): leaks.append(label)
tracked=subprocess.check_output(['git','ls-files','-z'],cwd=root).decode().split('\0')
for name in tracked:
    p=root/name
    if name and p.is_file(): check(p.read_bytes(),name)
for p in [*root.glob('*.log'),*root.joinpath('deliver/logs').glob('*.log')]:
    check(p.read_bytes(),str(p.relative_to(root)))
objects=subprocess.check_output(['git','rev-list','--objects','--all'],cwd=root).decode().splitlines()
for line in objects:
    oid=line.split(' ',1)[0]
    if subprocess.check_output(['git','cat-file','-t',oid],cwd=root).strip()==b'blob':
        check(subprocess.check_output(['git','cat-file','-p',oid],cwd=root),'Git blob '+oid)
for p in root.joinpath('deliver').glob('yixia-*.apk'):
    with zipfile.ZipFile(p) as archive:
        for name in archive.namelist(): check(archive.read(name),p.name+':'+name)
if leaks:
    print('Secret scan FAILED; affected paths (values suppressed):')
    for label in sorted(set(leaks)): print(label)
    sys.exit(1)
print('Secret scan PASS: tracked files, full Git blob history, logs and release APK contents; secret values never printed.')
