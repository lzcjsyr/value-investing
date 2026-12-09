-- 对称统一 moat / risk 与 vi_judgment 的多对多归属：
--   vi_lnk_risk_judgments → vi_lnk_judgment_risks，与 vi_lnk_judgment_moats 镜像对称（归属统一收口到 vi_judgment 端）。
-- 先运行 nocobase/backup.sh。单事务、幂等、可重复执行。
-- 原地改名，不删表重建，零数据丢失；迁移前后行数不一致即回滚。
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = public;

DO $$
DECLARE
  rows_before bigint;
  rows_after bigint;
BEGIN
  -- ---------------------------------------------------------------- Step 1.1 原地改名
  IF to_regclass('public.vi_lnk_risk_judgments') IS NOT NULL
     AND to_regclass('public.vi_lnk_judgment_risks') IS NULL THEN

    SELECT count(*) INTO rows_before FROM vi_lnk_risk_judgments;
    IF rows_before <> 31 THEN
      RAISE EXCEPTION 'vi_lnk_risk_judgments 行数不是预期的 31 条（实际 % 条），迁移中止', rows_before;
    END IF;

    LOCK TABLE vi_lnk_risk_judgments IN ACCESS EXCLUSIVE MODE;
    ALTER TABLE vi_lnk_risk_judgments RENAME TO vi_lnk_judgment_risks;

    -- 约束与索引同步改名，保持与 vi_lnk_judgment_moats 一致的命名。
    IF EXISTS (SELECT 1 FROM pg_constraint
               WHERE conrelid = 'vi_lnk_judgment_risks'::regclass AND conname = 'vi_lnk_risk_judgments_pkey') THEN
      ALTER TABLE vi_lnk_judgment_risks RENAME CONSTRAINT vi_lnk_risk_judgments_pkey TO vi_lnk_judgment_risks_pkey;
    END IF;
    IF EXISTS (SELECT 1 FROM pg_constraint
               WHERE conrelid = 'vi_lnk_judgment_risks'::regclass AND conname = 'vi_lnk_risk_judgments_judgment_id_fkey') THEN
      ALTER TABLE vi_lnk_judgment_risks RENAME CONSTRAINT vi_lnk_risk_judgments_judgment_id_fkey
        TO vi_lnk_judgment_risks_judgment_id_fkey;
    END IF;
    IF EXISTS (SELECT 1 FROM pg_constraint
               WHERE conrelid = 'vi_lnk_judgment_risks'::regclass AND conname = 'vi_lnk_risk_judgments_risk_id_fkey') THEN
      ALTER TABLE vi_lnk_judgment_risks RENAME CONSTRAINT vi_lnk_risk_judgments_risk_id_fkey
        TO vi_lnk_judgment_risks_risk_id_fkey;
    END IF;
    IF EXISTS (SELECT 1 FROM pg_class c JOIN pg_index i ON i.indexrelid = c.oid
               WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vi_lnk_risk_judgments_judgment_id') THEN
      ALTER INDEX vi_lnk_risk_judgments_judgment_id RENAME TO vi_lnk_judgment_risks_judgment_id;
    END IF;
    IF EXISTS (SELECT 1 FROM pg_class c JOIN pg_index i ON i.indexrelid = c.oid
               WHERE c.relnamespace = 'public'::regnamespace AND c.relname = 'vi_lnk_risk_judgments_risk_id') THEN
      ALTER INDEX vi_lnk_risk_judgments_risk_id RENAME TO vi_lnk_judgment_risks_risk_id;
    END IF;

    -- ---------------------------------------------------------------- Step 1.2 零数据丢失校验
    SELECT count(*) INTO rows_after FROM vi_lnk_judgment_risks;
    IF rows_after <> rows_before THEN
      RAISE EXCEPTION '改名后行数 % 与迁移前 % 不一致，迁移中止', rows_after, rows_before;
    END IF;
    RAISE NOTICE 'vi_lnk_risk_judgments → vi_lnk_judgment_risks 完成，% 条关联记录原样保留', rows_after;
  ELSE
    RAISE NOTICE 'vi_lnk_judgment_risks 已存在，跳过改名';
  END IF;

  -- ---------------------------------------------------------------- Step 1.3 结构补齐（重复执行时幂等）
  IF to_regclass('public.vi_lnk_judgment_risks') IS NOT NULL THEN
    ALTER TABLE vi_lnk_judgment_risks ALTER COLUMN "createdAt" SET DEFAULT now();
    ALTER TABLE vi_lnk_judgment_risks ALTER COLUMN "updatedAt" SET DEFAULT now();
    COMMENT ON TABLE vi_lnk_judgment_risks IS '假设依据 ↔ 相关风险（多对多）';
    ALTER TABLE vi_lnk_judgment_risks OWNER TO vi_workbench;

    -- 与 vi_lnk_judgment_moats 一致：两个外键都必须级联删除。
    IF EXISTS (SELECT 1 FROM pg_constraint
               WHERE conrelid = 'vi_lnk_judgment_risks'::regclass AND contype = 'f' AND confdeltype <> 'c') THEN
      RAISE EXCEPTION 'vi_lnk_judgment_risks 存在未配置 ON DELETE CASCADE 的外键，迁移中止';
    END IF;
    IF (SELECT count(*) FROM pg_constraint
        WHERE conrelid = 'vi_lnk_judgment_risks'::regclass AND contype = 'f') <> 2 THEN
      RAISE EXCEPTION 'vi_lnk_judgment_risks 应有 2 个外键，迁移中止';
    END IF;
  END IF;
END $$;

COMMIT;
