#!/usr/bin/env bash
set -euo pipefail
YIXIA_PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
cd "$YIXIA_PROJECT_ROOT"
source scripts/env.sh
umask 077
if [[ -f .local/signing/release.properties || -f .local/signing/yixia-release.jks ]]; then
  printf '%s\n' 'Release signing material already exists; nothing changed.'
  exit 0
fi
if [[ "${1:-}" != --new-identity ]]; then
  printf '%s\n' 'Restore the existing signing-key-backup release with scripts/restore-signing.sh. Creating a different signing identity requires --new-identity.' >&2
  exit 1
fi
mkdir -p .local/signing
export YIXIA_SIGNING_PASSWORD
YIXIA_SIGNING_PASSWORD=$(python3 -c 'import secrets; print(secrets.token_urlsafe(36))')
keytool -genkeypair -keystore .local/signing/yixia-release.jks -storetype PKCS12 -alias yixia-release -keyalg RSA -keysize 3072 -validity 10000 -storepass:env YIXIA_SIGNING_PASSWORD -keypass:env YIXIA_SIGNING_PASSWORD -dname 'CN=Yixia Private Android, OU=Personal, O=Yixia, C=CN' >/dev/null 2>&1
python3 - <<'PY'
import os,pathlib
p=pathlib.Path('.local/signing/release.properties')
p.write_text('storeFile='+str(pathlib.Path('.local/signing/yixia-release.jks').resolve())+'\nkeyAlias=yixia-release\nstorePassword='+os.environ['YIXIA_SIGNING_PASSWORD']+'\nkeyPassword='+os.environ['YIXIA_SIGNING_PASSWORD']+'\n')
p.chmod(0o600)
PY
unset YIXIA_SIGNING_PASSWORD
printf '%s\n' 'Private release signing key created in .local/signing (excluded from Git and source backups).'
