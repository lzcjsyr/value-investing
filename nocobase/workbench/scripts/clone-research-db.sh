#!/usr/bin/env bash
# Open a separate workbench database from either a V2 snapshot or the repository seeds.
set -euo pipefail
cd "$(dirname "$0")/../.."
umask 077
export LC_ALL=C

case "${1:-}" in
  '') seed=0 ;;
  --seed) seed=1 ;;
  *) printf '%s\n' '用法：clone-research-db.sh [--seed]' >&2; exit 2 ;;
esac

if [ -e workbench/.env.local ]; then
  printf '%s\n' 'workbench/.env.local 已存在。请保留已有数据库和凭证。' >&2
  exit 1
fi

pg() { docker compose exec -T postgres "$@"; }
psql_admin() { pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d postgres "$@"; }
db_exists=$(psql_admin -At -c "SELECT 1 FROM pg_database WHERE datname='vi_workbench'")
role_exists=$(psql_admin -At -c "SELECT 1 FROM pg_roles WHERE rolname='vi_workbench'")
if [ -n "$db_exists$role_exists" ]; then
  printf '%s\n' '已存在 vi_workbench 数据库或角色。为避免覆盖，停止复制。' >&2
  exit 1
fi

password=$(openssl rand -hex 24)
staging=$(mktemp -d)
restore_list="/tmp/vi-workbench-$(basename "$staging").list"
created_role=0
created_db=0
complete=0
cleanup() {
  if [ "$complete" -eq 0 ]; then
    if [ "$created_db" -eq 1 ]; then psql_admin -c 'DROP DATABASE vi_workbench' || true; fi
    if [ "$created_role" -eq 1 ]; then psql_admin -c 'DROP ROLE vi_workbench' || true; fi
  fi
  rm -rf "$staging"
  if [ "$seed" -eq 0 ]; then pg rm -f "$restore_list" || true; fi
}
trap cleanup EXIT

if [ "$seed" -eq 0 ]; then
  pg pg_dump -U nocobase -d nocobase --schema=public --format=custom --no-owner --no-acl > "$staging/archive"
  # The TOC selection keeps vi_ tables, views, sequences, functions, triggers and constraints.
  pg pg_restore --list < "$staging/archive" | awk '/^;/ || / public vi_/' > "$staging/restore.list"
  docker compose cp "$staging/restore.list" "postgres:$restore_list"
fi

printf "CREATE ROLE vi_workbench LOGIN PASSWORD '%s';\n" "$password" | psql_admin
created_role=1
psql_admin -c 'CREATE DATABASE vi_workbench OWNER vi_workbench'
created_db=1

if [ "$seed" -eq 0 ]; then
  pg pg_restore -U nocobase -d vi_workbench --role=vi_workbench --no-owner --no-acl \
    --single-transaction --exit-on-error --use-list="$restore_list" < "$staging/archive"
  pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
    < framework/sql/migrations/2026-11-27_fact_layer_dependencies.sql
  pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
    < framework/sql/migrations/2026-11-30_metric_display_basis.sql
  pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
    < framework/sql/migrations/2026-12-01_remove_metric_model_field.sql
else
  companies=(
    companies/600900_长江电力 companies/002078_太阳纸业
    companies/601668_中国建筑 companies/01698_腾讯音乐 companies/01810_小米集团
  )
  {
    printf 'SET ROLE vi_workbench;\n'
    cat framework/sql/{01_schema,02_calc,03_ui}.sql macro/seed.sql
    for company in "${companies[@]}"; do cat "$company/seed.sql"; done
    for company in "${companies[@]}"; do cat "$company/greenwald.sql"; done
    cat framework/sql/research_checks_seed.sql
  } | pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench
fi

pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-11-27_fin_stmt_sources.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-11-28_source_classification.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-11-28_source_material_type.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-11-28_tencent_music_consolidate_sources.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-11-28_tencent_music_source_register.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-11-30_tme_source_number.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-12-01_tme_quantitative_sources.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-12-01_tme_fact_sources.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-12-01_tme_fact_source_verification.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-12-01_tme_fact_event_review.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-12-01_tme_fact_review_completion.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-12-01_event_tracking_status.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-12-01_metric_three_categories.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-12-01_fact_categories.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-12-01_remove_event_category.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-12-01_remove_core_thesis.sql
if [ "$seed" -eq 0 ]; then
  # The historical canvas/scope scripts still reference the old metric column and position enum.
  pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench <<'SQL'
ALTER TABLE vi_biz_model_base ADD COLUMN IF NOT EXISTS metric text;
ALTER TABLE vi_value_chain_base DROP CONSTRAINT IF EXISTS vi_value_chain_position_check;
SQL
  pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
    < framework/sql/migrations/2026-12-02_business_model_canvases.sql
  pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
    < framework/sql/migrations/2026-12-02_business_research_scope.sql
  pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
    < framework/sql/migrations/2026-12-04_analysis_overviews.sql
  pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
    < framework/sql/migrations/2026-12-05_analysis_boundaries.sql
  pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
    < framework/sql/migrations/2026-12-05b_analysis_followup.sql
fi
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-12-03_fact_number.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-12-03_unify_code_columns.sql

# The audited cash-flow snapshot retains disclosure dashes and original labels.
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-12-03f_fin_stmt_notes_and_ci.sql
pg psql -q -X -v ON_ERROR_STOP=1 -U nocobase -d vi_workbench \
  < framework/sql/migrations/2026-12-04_tme_cf_item_normalization.sql

printf 'VI_DB_PASSWORD=%s\n' "$password" > workbench/.env.local
complete=1
printf '%s\n' '研究数据库 vi_workbench 已准备好。'
