-- 2026-12-13 框架修复：事实/来源编号计数器自愈
-- 问题：计数器表按当时的快照初始化，之后种子与导入都用显式编号写入，计数器落后于库内最大编号：
--   来源 5/6 个前缀落后（601668.SH 计数器 30 vs 实际 S050；002078.SZ 32/37；01698.HK 78/81；01810.HK 32/35；600900.SH 32/37）
--   事实 3/5 个前缀落后（01810.HK 56/57；600900.SH 23/25；601668.SH 32/34）
-- 后果：任何不带 code 的写入都会撞 UNIQUE(code) 失败；空库重建后计数器为空，种子用显式编号，
--       第一条自动编号会取到 001 再次撞号。
-- 修复：取号改为 max(计数器, 库内该前缀最大编号) + 1（空号仍不复用），并把计数器回填到库内最大编号。
BEGIN;

CREATE OR REPLACE FUNCTION vi_assign_fact_number() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  v_prefix text;
  v_max bigint;
  v_ordinal bigint;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.code IS NOT NULL THEN
    NEW.code := OLD.code;
    RETURN NEW;
  END IF;

  IF NEW.code IS NULL THEN
    SELECT coalesce(c.code, 'GLOBAL') INTO v_prefix
    FROM (SELECT NEW.company_id AS cid) x
    LEFT JOIN vi_company_base c ON c.id = x.cid;

    -- 计数器可能落后于库内已有编号（种子与导入用显式编号），取两者较大值再 +1
    SELECT coalesce(max(substring(f.code FROM '-F([0-9]+)$')::bigint), 0) INTO v_max
    FROM vi_fact_base f
    WHERE f.code LIKE v_prefix || '-F%';

    INSERT INTO vi_fact_number_counter (prefix, last_value)
    VALUES (v_prefix, v_max + 1)
    ON CONFLICT (prefix) DO UPDATE
    SET last_value = greatest(vi_fact_number_counter.last_value, v_max) + 1
    RETURNING last_value INTO v_ordinal;

    NEW.code := v_prefix || '-F' || lpad(v_ordinal::text, greatest(3, length(v_ordinal::text)), '0');
  END IF;

  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION vi_assign_source_number() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  v_prefix text;
  v_max bigint;
  v_ordinal bigint;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.code IS NOT NULL THEN
    NEW.code := OLD.code;
    RETURN NEW;
  END IF;

  IF NEW.code IS NULL THEN
    SELECT coalesce(c.code, 'GLOBAL') INTO v_prefix
    FROM (SELECT NEW.company_id AS cid) x
    LEFT JOIN vi_company_base c ON c.id = x.cid;

    -- 计数器可能落后于库内已有编号（种子与导入用显式编号），取两者较大值再 +1
    SELECT coalesce(max(substring(s.code FROM '-S([0-9]+)$')::bigint), 0) INTO v_max
    FROM vi_source_base s
    WHERE s.code LIKE v_prefix || '-S%';

    INSERT INTO vi_source_number_counter (prefix, last_value)
    VALUES (v_prefix, v_max + 1)
    ON CONFLICT (prefix) DO UPDATE
    SET last_value = greatest(vi_source_number_counter.last_value, v_max) + 1
    RETURNING last_value INTO v_ordinal;

    NEW.code := v_prefix || '-S' || lpad(v_ordinal::text, greatest(3, length(v_ordinal::text)), '0');
  END IF;

  RETURN NEW;
END $$;

-- 计数器回填到库内最大编号（只升不降，空号不复用）
UPDATE vi_fact_number_counter c SET last_value = greatest(c.last_value, m.maxnum)
FROM (SELECT split_part(code, '-F', 1) AS prefix, max(substring(code FROM '-F([0-9]+)$')::int) AS maxnum
      FROM vi_fact_base WHERE code ~ '-F[0-9]+$' GROUP BY 1) m
WHERE m.prefix = c.prefix;

UPDATE vi_source_number_counter c SET last_value = greatest(c.last_value, m.maxnum)
FROM (SELECT split_part(code, '-S', 1) AS prefix, max(substring(code FROM '-S([0-9]+)$')::int) AS maxnum
      FROM vi_source_base WHERE code ~ '-S[0-9]+$' GROUP BY 1) m
WHERE m.prefix = c.prefix;

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
VALUES (DATE '2026-12-13',
  '编号计数器自愈',
  'vi_assign_fact_number / vi_assign_source_number / 两张计数器表',
  '计数器落后于库内最大编号（来源 5/6 个前缀、事实 3/5 个前缀）',
  '取号改为 max(计数器, 库内该前缀最大编号)+1；计数器回填到库内最大编号',
  '计数器落后会让不带 code 的写入撞 UNIQUE(code)；空库重建后计数器为空，种子用显式编号，第一条自动编号会取到 001 再次撞号',
  '2026-12-13 核对：601668.SH 来源计数器 30 vs 实际 S050；01810.HK 事实计数器 56 vs 实际 F057；600900.SH 事实 23 vs F025；601668.SH 事实 32 vs F034',
  '迁移后自测：不带 code 插入来源取到 601668.SH-S051（见同日 F032 迁移）',
  NULL);

COMMIT;
