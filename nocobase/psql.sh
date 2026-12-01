#!/bin/sh
# 研究数据命令。VI_DB_NAME=nocobase 可以显式访问旧版数据库。
cd "$(dirname "$0")" || exit 1
database=${VI_DB_NAME:-}
if [ -z "$database" ]; then
  database=nocobase
  if [ -f workbench/.env.local ]; then database=vi_workbench; fi
fi
if [ "$1" = "-f" ]; then
  docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U nocobase -d "$database" -q < "$2"
else
  docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U nocobase -d "$database" "$@"
fi
