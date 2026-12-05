#!/bin/sh
# 研究数据命令，默认连接研究库 vi_workbench。VI_DB_NAME 可指定其他数据库。
cd "$(dirname "$0")" || exit 1
database=${VI_DB_NAME:-vi_workbench}
if [ "$1" = "-f" ]; then
  docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U nocobase -d "$database" -q < "$2"
else
  docker compose exec -T postgres psql -v ON_ERROR_STOP=1 -U nocobase -d "$database" "$@"
fi
