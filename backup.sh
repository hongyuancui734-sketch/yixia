#!/usr/bin/env bash
set -euo pipefail
root=/workspace/yixia-codex
destination=/workspace/backups/yixia-codex
mkdir -p "$destination"
exec 9>"$destination/.backup.lock"
flock 9
stamp=$(date +%Y%m%d-%H%M%S)
target="$destination/yixia-codex-$stamp.tar.gz"
if [[ -e "$target" ]]; then sleep 1; target="$destination/yixia-codex-$(date +%Y%m%d-%H%M%S).tar.gz"; fi
partial="$target.partial"
trap 'rm -f "$partial"' EXIT
# Live log files may grow during tar. Exit 1 denotes that benign snapshot race.
set +e
tar --warning=no-file-changed --exclude='./app/build' --exclude='*/build' --exclude='*/.dart_tool' --exclude='*/.test-runs' --exclude='*/.gradle' --exclude='./.local' --exclude='./.tooling' --exclude='*.env' --exclude='.env*' --exclude='*.jks' --exclude='*.keystore' --exclude='key.properties' --exclude='*credentials*.json' --exclude='*secret*.json' -czf "$partial" -C "$root" .
status=$?
set -e
[[ $status -le 1 ]] || exit "$status"
gzip -t "$partial"
mv "$partial" "$target"
python3 - "$destination" <<'PY'
import pathlib, sys
files=sorted(pathlib.Path(sys.argv[1]).glob('yixia-codex-*.tar.gz'))
for path in files[:-10]: path.unlink()
print('Backup verified:', files[-1].name, '| retained:', min(len(files),10))
PY
