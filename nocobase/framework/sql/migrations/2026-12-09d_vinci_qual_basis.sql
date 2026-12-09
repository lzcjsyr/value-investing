-- 为关键企业「万喜（VINCI）」（id = 300）补挂定性依据，消除全库唯一溯源缺口。
-- 数字全部取自万喜官网 Finance 页面（Core businesses key figures，2025 财年），
-- 与官网全年业绩新闻稿一致；不使用任何库外推测值。
-- 先运行 nocobase/backup.sh。单事务、幂等、可重复执行。
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = public;

DO $vinci$
DECLARE
  company bigint;
  source_id bigint;
  fact_id bigint;
BEGIN
  SELECT id INTO STRICT company FROM vi_company_base WHERE code = '601668.SH';

  -- 1. 登记来源：万喜官网披露的核心业务关键数据（发行人一手发布）
  SELECT id INTO source_id FROM vi_source_base
  WHERE company_id = company AND title = '万喜（VINCI）官网：2025 财年核心业务关键数据';

  IF source_id IS NULL THEN
    INSERT INTO vi_source_base (company_id, title, publisher, publish_date, url,
                                classification, verify_status, summary, notes)
    VALUES (
      company,
      '万喜（VINCI）官网：2025 财年核心业务关键数据',
      'VINCI SA',
      '2026-02-05',
      'https://www.vinci.com/vinci.nsf/en/item/finance-results-core-businesses.htm',
      '财报',
      '数值已核对',
      '万喜 2025 财年分业务营收、EBITDA、经常性营业利润、归母净利与净金融负债（单位：百万欧元）。'
      || '营收 74,599（不含特许经营子公司由集团外公司承建的工程）；特许经营 12,219、能源解决方案 29,612、建筑 33,241。'
      || 'EBITDA 13,507（占营收 18.1%），其中特许经营 8,169（66.9%）、能源解决方案 2,805（9.5%）、建筑 2,194（6.6%）。'
      || '经常性营业利润 9,558（12.8%），其中特许经营 5,935（48.6%）、能源解决方案 2,250（7.6%）、建筑 1,356（4.1%）。'
      || '归母净利 4,903，其中国际 56%、法国 44%；剔除法国大企业特别税负（对净利影响 4.49 亿欧元）后为 5,352。',
      '官网 Finance 页面为发行人一手发布，数字与 2026-02-05 全年业绩新闻稿一致。'
      || '页面注明营收口径不含特许经营子公司由集团外公司承建的工程；合并口径总营收为 75,372 百万欧元。'
      || '2025 年法国高速公路车流量仅 +0.9%，特许经营营收增长主要来自费率机制与并表。'
    )
    RETURNING id INTO source_id;
  END IF;

  -- 2. 登记定性事实：万喜的利润来源结构，支撑关键企业的「相对强弱」判断
  SELECT id INTO fact_id FROM vi_fact_base
  WHERE company_id = company AND title = '万喜利润来源结构';

  IF fact_id IS NULL THEN
    INSERT INTO vi_fact_base (company_id, title, category, statement, occurred_at,
                              verify_status, source_id, notes)
    VALUES (
      company,
      '万喜利润来源结构',
      '经营',
      '万喜 2025 财年营收 745.99 亿欧元，其中建筑 332.41 亿欧元（占 45%）、能源解决方案 296.12 亿欧元（占 40%）、'
      || '特许经营 122.19 亿欧元（仅占 16%）。但利润结构相反：特许经营以 16% 的营收贡献 59.35 亿欧元经常性营业利润'
      || '（利润率 48.6%，EBITDA 利润率 66.9%），建筑以 45% 的营收只贡献 13.56 亿欧元（利润率 4.1%）。'
      || '归母净利 49.03 亿欧元中特许经营贡献 29.51 亿欧元（60%），其中国际部分占 56%。'
      || '特许经营主体为万喜高速公路（4,443 公里法国收费高速公路，2025 年营收 67.33 亿欧元）与万喜机场'
      || '（14 国 70 余座机场，2025 年旅客 3.34 亿人次、营收 47.96 亿欧元）。'
      || '2025 年法国高速公路车流量仅增长 0.9%，特许经营营收增长来自费率机制与并表，而非通行量。',
      '2025',
      '待核验',
      source_id,
      '对照中国建筑：同为建筑承包商，但万喜的利润主要来自有定价权的特许经营资产，'
      || '中国建筑的 PPP 回报由政府付费，本质是对地方政府的长期债权。'
      || '数字取自万喜官网核心业务关键数据页，待与年报原文逐项核对。'
    )
    RETURNING id INTO fact_id;
  END IF;

  -- 3. 关联到关键企业万喜（id = 300）
  INSERT INTO vi_lnk_entity_qual_basis (entity_id, fact_id)
  SELECT 300, fact_id
  WHERE EXISTS (SELECT 1 FROM vi_entity_base WHERE id = 300 AND company_id = company)
  ON CONFLICT DO NOTHING;
END
$vinci$;

COMMIT;
