#!/usr/bin/env bash
# Run interactively: OpenSSL reads the archive password without echoing it.
set -euo pipefail
YIXIA_PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$YIXIA_PROJECT_ROOT"
source scripts/env.sh
umask 077
if [[ -e .local/signing ]]; then
  printf '%s\n' 'Existing .local/signing is preserved. Move it aside yourself only if a restore is intended.' >&2
  exit 1
fi
mkdir -p .local
YIXIA_RESTORE_TEMP=$(mktemp -d "$YIXIA_PROJECT_ROOT/.local/signing-restore.XXXXXX")
trap 'rm -rf -- "$YIXIA_RESTORE_TEMP"' EXIT
if [[ $# -gt 0 ]]; then
  cp -- "$1" "$YIXIA_RESTORE_TEMP/yixia-signing-key.tar.gz.enc"
else
  gh release download signing-key-backup --repo hongyuancui734-sketch/yixia \
    --pattern yixia-signing-key.tar.gz.enc --dir "$YIXIA_RESTORE_TEMP"
fi
python3 - "$YIXIA_RESTORE_TEMP/yixia-signing-key.tar.gz.enc" <<'PY'
import hashlib,pathlib,sys
expected='6a84e96c1c14231da079d0946ac4ba9ddede8a31907233a275193a047e3e8cca'
if hashlib.sha256(pathlib.Path(sys.argv[1]).read_bytes()).hexdigest()!=expected:
    raise SystemExit('Encrypted backup hash differs from the reviewed release. Confirm a replacement with the owner; nothing restored.')
PY
openssl enc -d -aes-256-cbc -pbkdf2 -iter 600000 \
  -in "$YIXIA_RESTORE_TEMP/yixia-signing-key.tar.gz.enc" \
  -out "$YIXIA_RESTORE_TEMP/signing.tar.gz"
python3 scripts/signing_restore.py "$YIXIA_RESTORE_TEMP/signing.tar.gz"
