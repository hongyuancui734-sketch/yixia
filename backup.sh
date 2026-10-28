#!/usr/bin/env bash
# 宏源 2026-10-28：本地 tar 备份已停用，改为推送到 GitHub 私有仓库 hongyuancui734-sketch/yixia
set -e
YIXIA_PROJECT_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
cd "$YIXIA_PROJECT_ROOT"
git push -q origin HEAD:master && echo "pushed to GitHub: $(git rev-parse --short HEAD)"
