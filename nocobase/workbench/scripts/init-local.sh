#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
if ! command -v pnpm >/dev/null || ! node -e 'process.exit(Number(process.versions.node.split(".")[0]) >= 24 ? 0 : 1)'; then
  printf '%s\n' '需要 Node.js 24+ 和 pnpm 11。' >&2
  exit 1
fi
if [ ! -f config.yml ]; then
  pnpm install --frozen-lockfile
  pnpm nocobase config init --dialect sqlite --json
fi
mkdir -p ../storage/v3-migration
login=../storage/v3-migration/admin-login
if [ ! -f "$login" ]; then
  printf 'INITIAL_ADMIN_USERNAME=nocobase\nINITIAL_ADMIN_EMAIL=admin@nocobase.com\nINITIAL_ADMIN_PASSWORD=%s\n' "$(openssl rand -hex 18)" > "$login"
fi
if [ ! -f .env.local ]; then
  ./scripts/clone-research-db.sh "$@"
fi
printf '%s\n' '应用配置已准备好。运行 docker compose up -d --build workbench。'
