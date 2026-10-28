#!/usr/bin/env python3
"""Verify and restore a source backup into an isolated directory, then run git fsck."""
import pathlib, tarfile, subprocess, tempfile, os
root=pathlib.Path(__file__).resolve().parents[1]
archives=sorted(pathlib.Path(os.environ.get('YIXIA_ARCHIVE_DIR', '/workspace/backups/yixia-codex')).glob('yixia-codex-*.tar.gz'))
assert archives and len(archives)<=10, 'Backup retention invalid'
latest=archives[-1]
with tempfile.TemporaryDirectory(prefix='backup-check-',dir=root/'.local') as directory:
    with tarfile.open(latest,'r:gz') as archive:
        names=set(n.removeprefix('./') for n in archive.getnames())
        for expected in ['.git/HEAD','docs/DECISIONS.md','codex.log','backup.sh','app/lib/main.dart']:
            assert expected in names, 'Missing required backup member: '+expected
        assert not any(n.startswith('.local/') or n.startswith('.tooling/') or '/build/' in n or '/.dart_tool/' in n for n in names), 'Unexpected cache or secret directory'
        archive.extractall(directory,filter='data')
    result=subprocess.run(['git','-C',directory,'fsck','--full'],stdout=subprocess.PIPE,stderr=subprocess.STDOUT)
    assert result.returncode==0,'Git integrity check failed'
    head=subprocess.check_output(['git','-C',directory,'rev-parse','--short','HEAD']).decode().strip()
print(f'Backup restore PASS: {latest.name}; Git {head}; required sources/logs present; retained={len(archives)}')
