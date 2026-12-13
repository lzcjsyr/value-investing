-- Run on a seeded or upgraded research database. All changes roll back.
\set ON_ERROR_STOP on
BEGIN;

DO $$
DECLARE
  company bigint;
  business bigint;
  other_business bigint;
  foreign_business bigint;
  growth_row bigint;
  revenue_plan_json jsonb;
  judgment bigint;
  moat bigint;
  check_status text;
  check_detail text;
BEGIN
  SELECT id INTO STRICT company FROM vi_company_base WHERE code='01698.HK';
  SELECT id INTO STRICT business FROM vi_business_base WHERE company_id=company AND code='B1';
  SELECT id,revenue_plan INTO STRICT growth_row,revenue_plan_json FROM vi_growth_base WHERE company_id=company AND business_id=business;
  INSERT INTO vi_business_base (company_id, code, name)
  VALUES (company, 'test-g04-other-division', 'G04 test scope') RETURNING id INTO other_business;
  SELECT b.id INTO STRICT foreign_business FROM vi_business_base b JOIN vi_company_base c ON c.id=b.company_id
  WHERE c.code='01810.HK' AND b.code='E1';
  IF NOT EXISTS (SELECT 1 FROM vi_moat_base WHERE business_id=foreign_business AND code='M7') THEN
    RAISE EXCEPTION 'Xiaomi M7 should appear under the phone and AIoT research business';
  END IF;
  INSERT INTO vi_judgment_base (company_id,code,title) VALUES (company,'TEST-G04','G04 test') RETURNING id INTO judgment;
  INSERT INTO vi_moat_base (company_id,business_id,code,title,verdict)
  VALUES (company,business,'TEST-G04','G04 test','强壁垒') RETURNING id INTO moat;

  DELETE FROM vi_lnk_growth_judgments WHERE growth_id=growth_row;
  INSERT INTO vi_lnk_growth_judgments (growth_id,judgment_id,"createdAt","updatedAt") VALUES (growth_row,judgment,now(),now());
  INSERT INTO vi_lnk_judgment_moats (judgment_id,moat_id,"createdAt","updatedAt") VALUES (judgment,moat,now(),now());
  UPDATE vi_growth_base SET ronic=vi_hurdle()+0.05,growth=0.03,revenue_plan=NULL WHERE id=growth_row;

  SELECT result INTO STRICT check_status FROM vi_check WHERE company_id=company AND code='G04';
  IF check_status <> '通过' THEN RAISE EXCEPTION 'G04 should accept a real moat in the same business'; END IF;

  UPDATE vi_moat_base SET business_id=other_business WHERE id=moat;
  SELECT result INTO STRICT check_status FROM vi_check WHERE company_id=company AND code='G04';
  IF check_status <> '提示' THEN RAISE EXCEPTION 'G04 accepted a moat from another business'; END IF;

  UPDATE vi_growth_base SET growth=0 WHERE id=growth_row;
  SELECT result,detail INTO STRICT check_status,check_detail FROM vi_check WHERE company_id=company AND code='G04';
  IF check_status <> '通过' OR check_detail <> '暂无采用高于门槛 RONIC 的增长假设' THEN
    RAISE EXCEPTION 'G04 should ignore high RONIC for a flat business without a revenue plan';
  END IF;

  IF revenue_plan_json IS NULL THEN RAISE EXCEPTION 'Tencent revenue plan is missing in the test fixture'; END IF;
  UPDATE vi_growth_base SET revenue_plan=revenue_plan_json WHERE id=growth_row;
  SELECT result INTO STRICT check_status FROM vi_check WHERE company_id=company AND code='G04';
  IF check_status <> '提示' THEN RAISE EXCEPTION 'G04 should check a revenue plan even when simple growth is zero'; END IF;

  UPDATE vi_moat_base SET business_id=NULL WHERE id=moat;
  SELECT result INTO STRICT check_status FROM vi_check WHERE company_id=company AND code='G04';
  IF check_status <> '通过' THEN RAISE EXCEPTION 'G04 should accept a real group-level moat'; END IF;

  UPDATE vi_moat_base SET verdict='伪壁垒' WHERE id=moat;
  SELECT result INTO STRICT check_status FROM vi_check WHERE company_id=company AND code='G04';
  IF check_status <> '提示' THEN RAISE EXCEPTION 'G04 accepted a false moat'; END IF;

  -- 窄壁垒不是强壁垒：G04 只认强壁垒。
  UPDATE vi_moat_base SET verdict='窄壁垒' WHERE id=moat;
  SELECT result INTO STRICT check_status FROM vi_check WHERE company_id=company AND code='G04';
  IF check_status <> '提示' THEN RAISE EXCEPTION 'G04 accepted a narrow moat'; END IF;

  UPDATE vi_moat_base SET verdict='强壁垒' WHERE id=moat;
  UPDATE vi_growth_base SET ronic=vi_hurdle() WHERE id=growth_row;
  SELECT result INTO STRICT check_status FROM vi_check WHERE company_id=company AND code='G04';
  IF check_status <> '通过' THEN RAISE EXCEPTION 'G04 should allow a return equal to the hurdle'; END IF;

  BEGIN
    UPDATE vi_moat_base SET business_id=foreign_business WHERE id=moat;
    RAISE EXCEPTION 'A moat was assigned to another company';
  EXCEPTION WHEN foreign_key_violation THEN
    NULL;
  END;
END $$;

DO $$
DECLARE
  company bigint;
  business bigint;
  debt bigint;
  basis text;
  analyzed boolean;
  check_status text;
BEGIN
  INSERT INTO vi_company (code) VALUES ('TEST-G07') RETURNING id INTO company;
  SELECT capital_basis INTO STRICT basis FROM vi_company_base WHERE id = company;
  IF basis <> '企业' THEN RAISE EXCEPTION 'Company default capital basis should be enterprise'; END IF;

  INSERT INTO vi_business (company_id, code, name) VALUES (company, 'TEST', 'Test business') RETURNING id INTO business;
  SELECT in_analysis INTO STRICT analyzed FROM vi_business_base WHERE id = business;
  IF NOT analyzed THEN RAISE EXCEPTION 'New businesses should be included by default'; END IF;
  UPDATE vi_business SET in_analysis = false WHERE id = business;
  SELECT in_analysis INTO STRICT analyzed FROM vi_business_base WHERE id = business;
  IF analyzed THEN RAISE EXCEPTION 'The business edit view should persist the exclusion'; END IF;

  INSERT INTO vi_bs_item_base (company_id, category, name) VALUES (company, '有息负债', 'G07 test debt') RETURNING id INTO debt;
  UPDATE vi_company SET capital_basis = '股权' WHERE id = company;
  SELECT result INTO STRICT check_status FROM vi_check WHERE company_id = company AND code = 'G07';
  IF check_status <> '阻断' THEN RAISE EXCEPTION 'G07 should flag debt on an equity basis even before EPV is entered'; END IF;

  UPDATE vi_bs_item_base SET category = '经营负债' WHERE id = debt;
  SELECT result INTO STRICT check_status FROM vi_check WHERE company_id = company AND code = 'G07';
  IF check_status = '阻断' THEN RAISE EXCEPTION 'G07 should accept debt classified as operating liabilities'; END IF;
END $$;

DO $$
DECLARE
  company bigint;
  business bigint;
  other_business bigint;
  foreign_company bigint;
  foreign_business bigint;
  a bigint;
  b bigint;
  c bigint;
  next_business bigint;
  next_company bigint;
  downstream bigint;
  rule bigint;
  anonymous bigint;
  self_stage bigint;
  test record;
BEGIN
  SELECT c.id, s.id INTO STRICT company, business FROM vi_company_base c
  JOIN vi_business_base s ON s.company_id=c.id WHERE c.code='002078.SZ' AND s.code='B1';
  SELECT c.id, s.id INTO STRICT foreign_company, foreign_business FROM vi_company_base c
  JOIN vi_business_base s ON s.company_id=c.id WHERE c.code='01810.HK' AND s.code='E1';
  INSERT INTO vi_business_base (company_id, code, name)
  VALUES (company, 'TEST-CHAIN', '产业链边界测试') RETURNING id INTO other_business;

  INSERT INTO vi_value_chain (company_id,business_id,position,name,participant)
  VALUES (company,business,'上游','测试环节 A','测试 A') RETURNING id INTO a;
  INSERT INTO vi_value_chain (company_id,business_id,position,name,participant)
  VALUES (company,business,'上游','测试环节 B','测试 B') RETURNING id INTO b;
  INSERT INTO vi_value_chain (company_id,business_id,position,name,participant)
  VALUES (company,business,'上游','测试环节 C','测试 C') RETURNING id INTO c;
  INSERT INTO vi_value_chain (company_id,business_id,position,name,participant)
  VALUES (company,other_business,'上游','跨业务环节','跨业务测试') RETURNING id INTO next_business;
  INSERT INTO vi_value_chain (company_id,business_id,position,name,participant)
  VALUES (foreign_company,foreign_business,'上游','跨公司环节','跨公司测试') RETURNING id INTO next_company;
  INSERT INTO vi_value_chain (company_id,business_id,position,name,participant)
  VALUES (company,business,'下游','跨方向环节','跨方向测试') RETURNING id INTO downstream;
  INSERT INTO vi_value_chain (company_id,business_id,position,name,participant,parent_id)
  VALUES (company,business,'监管','规则环节','规则测试',a) RETURNING id INTO rule;

  -- 参与方概况可留空，空白占位符同样归一为 NULL
  INSERT INTO vi_value_chain (company_id,business_id,position,name,participant)
  VALUES (company,business,'上游','无参与方环节',NULL) RETURNING id INTO anonymous;
  UPDATE vi_value_chain SET participant=' — ' WHERE id=anonymous;
  IF EXISTS (SELECT 1 FROM vi_value_chain WHERE id=anonymous AND participant IS NOT NULL) THEN
    RAISE EXCEPTION '参与方概况应允许留空并把空白占位符归一为 NULL';
  END IF;

  -- 新建业务没有本环节节点：页面提供补充入口，数据库不自动插入
  INSERT INTO vi_value_chain (company_id,business_id,position,name)
  VALUES (company,other_business,'本环节','测试本环节') RETURNING id INTO self_stage;

  UPDATE vi_value_chain SET parent_id=a, key_scale=' — ' WHERE id=b;
  IF EXISTS (SELECT 1 FROM vi_value_chain WHERE id=b AND key_scale IS NOT NULL) THEN
    RAISE EXCEPTION '核心数据空白占位符应归一为 NULL';
  END IF;
  UPDATE vi_value_chain SET parent_id=b WHERE id=c;
  FOR test IN
    SELECT * FROM (VALUES
      ('拒绝缺环节名称', format('INSERT INTO vi_value_chain (company_id,business_id,position,name) VALUES (%s,%s,''上游'',NULL)',company,business), '23502'),
      ('拒绝空白环节名称', format('INSERT INTO vi_value_chain (company_id,business_id,position,name) VALUES (%s,%s,''上游'',''　'')',company,business), '23502'),
      ('拒绝自指', format('UPDATE vi_value_chain SET parent_id=%s WHERE id=%s',a,a), '23514'),
      ('拒绝二节点成环', format('UPDATE vi_value_chain SET parent_id=%s WHERE id=%s',b,a), '23514'),
      ('拒绝三节点成环', format('UPDATE vi_value_chain SET parent_id=%s WHERE id=%s',c,a), '23514'),
      ('拒绝跨业务', format('UPDATE vi_value_chain SET parent_id=%s WHERE id=%s',next_business,a), '23503'),
      ('拒绝跨公司', format('UPDATE vi_value_chain SET parent_id=%s WHERE id=%s',next_company,a), '23503'),
      ('拒绝跨交易方向', format('UPDATE vi_value_chain SET parent_id=%s WHERE id=%s',downstream,a), '23514'),
      ('拒绝改父节点方向使子节点跨方向', format('UPDATE vi_value_chain SET position=''下游'' WHERE id=%s',a), '23514'),
      ('拒绝非法方向', format('UPDATE vi_value_chain SET position=''内部'' WHERE id=%s',downstream), '23514'),
      ('拒绝非法变化方向', format('UPDATE vi_value_chain SET trend=''增强'' WHERE id=%s',a), '23514'),
      ('每块业务只能有一条本环节', format('INSERT INTO vi_value_chain (company_id,business_id,position,name) VALUES (%s,%s,''本环节'',''第二条本环节'')',company,business), '23505'),
      ('本环节不能设置衔接节点', format('UPDATE vi_value_chain SET parent_id=%s WHERE id=%s',a,self_stage), '23514')
    ) AS cases(label, sql, state)
  LOOP
    BEGIN
      EXECUTE test.sql;
    EXCEPTION WHEN foreign_key_violation OR check_violation OR not_null_violation OR unique_violation THEN
      IF SQLSTATE <> test.state THEN RAISE; END IF;
      RAISE NOTICE '%（%）', test.label, SQLERRM;
      CONTINUE;
    END;
    RAISE EXCEPTION '产业链写入校验失败：%',test.label;
  END LOOP;

  DELETE FROM vi_value_chain WHERE id = a;
  IF EXISTS (SELECT 1 FROM vi_value_chain WHERE id IN (b,rule) AND parent_id IS NOT NULL)
    OR NOT EXISTS (SELECT 1 FROM vi_value_chain WHERE id=c AND parent_id=b) THEN
    RAISE EXCEPTION '删除父节点应解除直接衔接，并保留后续分支';
  END IF;
  DELETE FROM vi_value_chain WHERE id = anonymous;
  DELETE FROM vi_value_chain WHERE id = self_stage;
  RAISE NOTICE '环节名称必填、参与方概况可空；监管可挂接交易节点；本环节唯一且无衔接节点；删除父节点后直接衔接置空，后续分支保留';
END $$;

DO $$
DECLARE
  company bigint;
  business bigint;
  other_business bigint;
  foreign_company bigint;
  foreign_business bigint;
  self_node bigint;
  node bigint;
  other_node bigint;
  foreign_node bigint;
  horizontal bigint;
  vertical bigint;
  view_row bigint;
  test record;
BEGIN
  IF to_regclass('public.vi_entity_base') IS NULL OR to_regclass('public.vi_entity') IS NULL THEN
    RAISE EXCEPTION '关键企业表或界面视图缺失';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns
    WHERE table_name='vi_lnk_entity_qual_basis' AND column_name='entity_id') THEN
    RAISE EXCEPTION '定性依据关联表列未改名为 entity_id';
  END IF;

  SELECT c.id, s.id INTO STRICT company, business FROM vi_company_base c
  JOIN vi_business_base s ON s.company_id=c.id WHERE c.code='002078.SZ' AND s.code='B1';
  SELECT c.id, s.id INTO STRICT foreign_company, foreign_business FROM vi_company_base c
  JOIN vi_business_base s ON s.company_id=c.id WHERE c.code='01810.HK' AND s.code='E1';
  INSERT INTO vi_business_base (company_id, code, name)
  VALUES (company, 'TEST-ENTITY', '关键企业边界测试') RETURNING id INTO other_business;

  -- 每块业务都应有且仅有一条本环节节点，迁移后已全部补齐
  SELECT id INTO STRICT self_node FROM vi_value_chain_base
  WHERE company_id=company AND business_id=business AND position='本环节';

  INSERT INTO vi_value_chain_base (company_id,business_id,position,name,participant)
  VALUES (company,business,'上游','企业边界测试环节','企业边界测试环节') RETURNING id INTO node;
  INSERT INTO vi_value_chain_base (company_id,business_id,position,name,participant)
  VALUES (company,other_business,'上游','跨业务环节','跨业务环节') RETURNING id INTO other_node;
  INSERT INTO vi_value_chain_base (company_id,business_id,position,name,participant)
  VALUES (foreign_company,foreign_business,'上游','跨公司环节','跨公司环节') RETURNING id INTO foreign_node;

  -- 挂在「本环节」的企业填关系，挂在外部环节的企业关系留空
  INSERT INTO vi_entity_base (company_id,business_id,name,relation,value_chain_id)
  VALUES (company,business,'本环节测试企业','直接竞争',self_node) RETURNING id INTO horizontal;
  INSERT INTO vi_entity_base (company_id,business_id,name,value_chain_id)
  VALUES (company,business,'纵向测试企业',node) RETURNING id INTO vertical;
  INSERT INTO vi_entity (company_id,business_id,name,relation,value_chain_id)
  VALUES (company,business,'视图写入企业','标杆对标',self_node) RETURNING id INTO view_row;
  IF NOT EXISTS (SELECT 1 FROM vi_entity_base
                 WHERE id=view_row AND relation='标杆对标' AND value_chain_id=self_node) THEN
    RAISE EXCEPTION '界面视图写入应落到关键企业基本表';
  END IF;

  -- 同一竞合公司可按视角拆成本环节与外部环节两条记录
  INSERT INTO vi_entity_base (company_id,business_id,name,relation,value_chain_id)
  VALUES (company,business,'纵向测试企业','直接竞争',self_node);

  FOR test IN
    SELECT * FROM (VALUES
      ('关键企业必须挂环节', format('INSERT INTO vi_entity_base (company_id,business_id,name,relation) VALUES (%s,%s,''无环节企业'',''直接竞争'')',company,business), '23502'),
      ('本环节企业必须填关系', format('INSERT INTO vi_entity_base (company_id,business_id,name,value_chain_id) VALUES (%s,%s,''无关系企业'',%s)',company,business,self_node), '23514'),
      ('外部环节企业不写横向关系', format('INSERT INTO vi_entity_base (company_id,business_id,name,relation,value_chain_id) VALUES (%s,%s,''关系冲突企业'',''直接竞争'',%s)',company,business,node), '23514'),
      ('关系取值受控', format('INSERT INTO vi_entity_base (company_id,business_id,name,relation,value_chain_id) VALUES (%s,%s,''非法关系企业'',''合作方'',%s)',company,business,self_node), '23514'),
      ('环节不可跨业务', format('INSERT INTO vi_entity_base (company_id,business_id,name,value_chain_id) VALUES (%s,%s,''跨业务企业'',%s)',company,business,other_node), '23503'),
      ('环节不可跨公司', format('INSERT INTO vi_entity_base (company_id,business_id,name,value_chain_id) VALUES (%s,%s,''跨公司企业'',%s)',company,business,foreign_node), '23503'),
      ('同视角同名去重', format('INSERT INTO vi_entity_base (company_id,business_id,name,relation,value_chain_id) VALUES (%s,%s,''本环节测试企业'',''替代品'',%s)',company,business,self_node), '23505'),
      ('本环节企业不可改挂外部环节', format('UPDATE vi_entity_base SET value_chain_id=%s WHERE id=%s',node,horizontal), '23514'),
      ('外部环节企业不可补写关系', format('UPDATE vi_entity_base SET relation=''直接竞争'' WHERE id=%s',vertical), '23514'),
      ('环节不可清空', format('UPDATE vi_entity_base SET value_chain_id=NULL WHERE id=%s',vertical), '23502'),
      ('仍挂有关键企业的环节不能删', format('DELETE FROM vi_value_chain_base WHERE id=%s',node), '23503'),
      ('已挂企业的环节不可切到本环节', format('UPDATE vi_value_chain_base SET position=''本环节'' WHERE id=%s',node), '23514'),
      ('已挂企业的本环节不可切到外部环节', format('UPDATE vi_value_chain_base SET position=''上游'' WHERE id=%s',self_node), '23514')
    ) AS cases(label, sql, state)
  LOOP
    BEGIN
      EXECUTE test.sql;
    EXCEPTION WHEN foreign_key_violation OR check_violation OR unique_violation OR not_null_violation THEN
      IF SQLSTATE <> test.state THEN RAISE; END IF;
      RAISE NOTICE '%（%）', test.label, SQLERRM;
      CONTINUE;
    END;
    RAISE EXCEPTION '关键企业写入校验失败：%',test.label;
  END LOOP;

  DELETE FROM vi_entity_base WHERE id IN (horizontal, vertical, view_row);
  DELETE FROM vi_entity_base WHERE company_id=company AND name='纵向测试企业';
  DELETE FROM vi_value_chain_base WHERE id IN (node, other_node, foreign_node);
  RAISE NOTICE '关键企业必挂环节：本环节填关系、外部环节留空；环节跨业务、跨公司与删除均被拒绝';
END $$;

-- 第一层双轨证据：14 张关联表齐全（含治理与资本配置），新增定量依据表可写入并级联删除。
DO $$
DECLARE
  missing text;
  company bigint;
  business bigint;
  node bigint;
  entity_row bigint;
  risk_row bigint;
  metric_row bigint;
BEGIN
  SELECT string_agg(name, '、') INTO missing
  FROM unnest(ARRAY[
    'vi_lnk_biz_model_qual_basis','vi_lnk_value_chain_qual_basis','vi_lnk_entity_qual_basis',
    'vi_lnk_moat_qual_basis','vi_lnk_governance_qual_basis','vi_lnk_risk_qual_basis','vi_lnk_judgment_qual_basis',
    'vi_lnk_biz_model_quant_basis','vi_lnk_value_chain_quant_basis','vi_lnk_entity_quant_basis',
    'vi_lnk_moat_quant_basis','vi_lnk_governance_quant_basis','vi_lnk_risk_quant_basis','vi_lnk_judgment_quant_basis'
  ]) AS name
  WHERE to_regclass('public.' || name) IS NULL;
  IF missing IS NOT NULL THEN
    RAISE EXCEPTION '第一层双轨依据关联表缺失：%', missing;
  END IF;

  -- 2026-12-09b 改名前的 9 张旧表名不应再有残留（改名后新名是 *_qual_basis / *_quant_basis）
  SELECT string_agg(name, '、') INTO missing
  FROM unnest(ARRAY[
    'vi_lnk_biz_model_facts','vi_lnk_value_chain_facts','vi_lnk_entity_facts','vi_lnk_moat_facts',
    'vi_lnk_risk_facts','vi_lnk_judgment_facts','vi_lnk_biz_model_basis_metrics',
    'vi_lnk_moat_basis_metrics','vi_lnk_judgment_basis_metrics'
  ]) AS name
  WHERE to_regclass('public.' || name) IS NOT NULL;
  IF missing IS NOT NULL THEN
    RAISE EXCEPTION '旧关联表名应已重命名，仍存在：%', missing;
  END IF;

  IF to_regclass('public.vi_lnk_risk_metrics') IS NULL
     OR to_regclass('public.vi_lnk_judgment_metrics') IS NULL THEN
    RAISE EXCEPTION '预警指标与跟踪指标关联表不应被改动';
  END IF;

  SELECT c.id, s.id INTO STRICT company, business FROM vi_company_base c
  JOIN vi_business_base s ON s.company_id=c.id WHERE c.code='002078.SZ' AND s.code='B1';
  SELECT id INTO STRICT node FROM vi_value_chain_base
  WHERE company_id=company AND business_id=business AND position='本环节';
  SELECT id INTO STRICT entity_row FROM vi_entity_base WHERE company_id=company LIMIT 1;
  SELECT id INTO STRICT risk_row FROM vi_risk_base WHERE company_id=company LIMIT 1;
  SELECT id INTO STRICT metric_row FROM vi_metric_base WHERE company_id=company LIMIT 1;

  -- 库内可能已挂有这一对（Phase 4.2 B 补过产业链与关键企业的定量依据），先清掉这一对再验证写入与级联
  DELETE FROM vi_lnk_value_chain_quant_basis WHERE value_chain_id=node AND metric_id=metric_row;
  DELETE FROM vi_lnk_entity_quant_basis WHERE entity_id=entity_row AND metric_id=metric_row;
  DELETE FROM vi_lnk_risk_quant_basis WHERE risk_id=risk_row AND metric_id=metric_row;

  INSERT INTO vi_lnk_value_chain_quant_basis (value_chain_id, metric_id) VALUES (node, metric_row);
  INSERT INTO vi_lnk_entity_quant_basis (entity_id, metric_id) VALUES (entity_row, metric_row);
  INSERT INTO vi_lnk_risk_quant_basis (risk_id, metric_id) VALUES (risk_row, metric_row);

  IF (SELECT count(*) FROM vi_lnk_value_chain_quant_basis WHERE value_chain_id=node AND metric_id=metric_row) <> 1
     OR (SELECT count(*) FROM vi_lnk_entity_quant_basis WHERE entity_id=entity_row AND metric_id=metric_row) <> 1
     OR (SELECT count(*) FROM vi_lnk_risk_quant_basis WHERE risk_id=risk_row AND metric_id=metric_row) <> 1 THEN
    RAISE EXCEPTION '新增定量依据关联表写入失败';
  END IF;

  -- 删除被引用的指标应级联清理三条关联
  DELETE FROM vi_metric_base WHERE id=metric_row;
  IF (SELECT count(*) FROM vi_lnk_value_chain_quant_basis WHERE value_chain_id=node AND metric_id=metric_row) <> 0
     OR (SELECT count(*) FROM vi_lnk_entity_quant_basis WHERE entity_id=entity_row AND metric_id=metric_row) <> 0
     OR (SELECT count(*) FROM vi_lnk_risk_quant_basis WHERE risk_id=risk_row AND metric_id=metric_row) <> 0 THEN
    RAISE EXCEPTION '新增定量依据关联表未配置级联删除';
  END IF;

  RAISE NOTICE '第一层 7 张分析表的定性依据与定量依据关联表齐全，写入与级联删除正常';
END $$;

-- 竞争壁垒与风险分析对称精简后的结构约束：跟踪指标关联表、4 档判定、risk 的业务归属。
DO $$
DECLARE
  company bigint;
  business bigint;
  foreign_business bigint;
  moat_row bigint;
  risk_row bigint;
  metric_row bigint;
  cascaded boolean;
BEGIN
  IF to_regclass('public.vi_lnk_moat_metrics') IS NULL THEN
    RAISE EXCEPTION 'vi_lnk_moat_metrics 应已创建';
  END IF;
  IF to_regclass('public.vi_moat_calc') IS NOT NULL OR to_regproc('public.vi_check_eval') IS NOT NULL THEN
    RAISE EXCEPTION '年度自动检查的视图与函数应已删除';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute WHERE attrelid = 'vi_moat_base'::regclass
             AND attname IN ('strength','mechanism','evidence','replication','threats','review_conditions',
                             'check_metric','check_op','check_threshold','check_years') AND NOT attisdropped) THEN
    RAISE EXCEPTION 'vi_moat_base 仍残留已删除的列';
  END IF;
  IF EXISTS (SELECT 1 FROM pg_attribute WHERE attrelid = 'vi_risk_base'::regclass
             AND attname IN ('mechanism','impact_estimate','horizon','early_warning','response','mitigants') AND NOT attisdropped) THEN
    RAISE EXCEPTION 'vi_risk_base 仍残留已删除的列';
  END IF;
  IF EXISTS (SELECT 1 FROM vi_moat_base WHERE verdict IS NOT NULL
             AND verdict NOT IN ('强壁垒','窄壁垒','待验证','伪壁垒')) THEN
    RAISE EXCEPTION 'vi_moat_base.verdict 出现 4 档以外的取值';
  END IF;

  SELECT c.id, s.id INTO STRICT company, business FROM vi_company_base c
  JOIN vi_business_base s ON s.company_id=c.id WHERE c.code='002078.SZ' AND s.code='B1';
  SELECT b.id INTO STRICT foreign_business FROM vi_business_base b JOIN vi_company_base c ON c.id=b.company_id
  WHERE c.code='01810.HK' AND b.code='E1';
  SELECT id INTO STRICT moat_row FROM vi_moat_base WHERE company_id=company LIMIT 1;
  SELECT id INTO STRICT risk_row FROM vi_risk_base WHERE company_id=company LIMIT 1;
  SELECT id INTO STRICT metric_row FROM vi_metric_base WHERE company_id=company LIMIT 1;

  -- 库内可能已挂有这一对，先清掉再验证写入与级联
  DELETE FROM vi_lnk_moat_metrics WHERE moat_id=moat_row AND metric_id=metric_row;
  INSERT INTO vi_lnk_moat_metrics (moat_id, metric_id) VALUES (moat_row, metric_row);
  IF (SELECT count(*) FROM vi_lnk_moat_metrics WHERE moat_id=moat_row AND metric_id=metric_row) <> 1 THEN
    RAISE EXCEPTION 'vi_lnk_moat_metrics 写入失败';
  END IF;

  -- risk 的所属业务可空（空＝集团级），但跨公司挂业务必须被拒。
  UPDATE vi_risk_base SET business_id=business WHERE id=risk_row;
  UPDATE vi_risk_base SET business_id=NULL WHERE id=risk_row;
  BEGIN
    UPDATE vi_risk_base SET business_id=foreign_business WHERE id=risk_row;
    RAISE EXCEPTION 'A risk was assigned to another company';
  EXCEPTION WHEN foreign_key_violation THEN
    NULL;
  END;

  -- 删除被引用的指标应级联清理壁垒跟踪指标关联
  DELETE FROM vi_metric_base WHERE id=metric_row;
  SELECT EXISTS (SELECT 1 FROM vi_lnk_moat_metrics WHERE moat_id=moat_row AND metric_id=metric_row) INTO cascaded;
  IF cascaded THEN
    RAISE EXCEPTION 'vi_lnk_moat_metrics 未配置级联删除';
  END IF;

  RAISE NOTICE '竞争壁垒与风险分析已对称精简：跟踪指标关联、4 档判定、风险业务归属约束均正常';
END $$;

-- 假设依据统一收口壁垒与风险：vi_lnk_judgment_risks 与 vi_lnk_judgment_moats 镜像对称。
DO $$
DECLARE
  company bigint;
  judgment_row bigint;
  risk_row bigint;
  stray text;
BEGIN
  IF to_regclass('public.vi_lnk_judgment_risks') IS NULL THEN
    RAISE EXCEPTION 'vi_lnk_judgment_risks 应已创建';
  END IF;
  IF to_regclass('public.vi_lnk_judgment_moats') IS NULL THEN
    RAISE EXCEPTION 'vi_lnk_judgment_moats 不应被改动';
  END IF;
  -- 联结表必须与 spec.py 声明的 23 张一一对应：改名残留、已废弃的旧表都会被这条拦住。
  SELECT string_agg(relname, '、' ORDER BY relname) INTO stray
  FROM pg_class
  WHERE relnamespace='public'::regnamespace AND relkind='r' AND relname LIKE 'vi\_lnk\_%'
    AND relname <> ALL (ARRAY[
      'vi_lnk_biz_model_qual_basis','vi_lnk_biz_model_quant_basis','vi_lnk_bs_item_judgments',
      'vi_lnk_company_macro_metrics','vi_lnk_entity_qual_basis','vi_lnk_entity_quant_basis',
      'vi_lnk_epv_judgments','vi_lnk_governance_qual_basis','vi_lnk_governance_quant_basis',
      'vi_lnk_growth_judgments','vi_lnk_judgment_metrics',
      'vi_lnk_judgment_moats','vi_lnk_judgment_qual_basis','vi_lnk_judgment_quant_basis',
      'vi_lnk_judgment_risks','vi_lnk_moat_metrics','vi_lnk_moat_qual_basis',
      'vi_lnk_moat_quant_basis','vi_lnk_risk_metrics','vi_lnk_risk_qual_basis',
      'vi_lnk_risk_quant_basis','vi_lnk_value_chain_qual_basis','vi_lnk_value_chain_quant_basis'
    ]);
  IF stray IS NOT NULL THEN
    RAISE EXCEPTION '库中存在 spec.py 未声明的联结表：%', stray;
  END IF;
  IF (SELECT pg_get_userbyid(relowner) FROM pg_class
      WHERE relnamespace='public'::regnamespace AND relname='vi_lnk_judgment_risks') <> 'vi_workbench' THEN
    RAISE EXCEPTION 'vi_lnk_judgment_risks 归属人应为 vi_workbench';
  END IF;
  IF (SELECT count(*) FROM pg_attrdef d JOIN pg_attribute a ON a.attrelid=d.adrelid AND a.attnum=d.adnum
      WHERE d.adrelid='vi_lnk_judgment_risks'::regclass AND a.attname IN ('createdAt','updatedAt')
        AND pg_get_expr(d.adbin,d.adrelid)='now()') <> 2 THEN
    RAISE EXCEPTION 'vi_lnk_judgment_risks 的 createdAt 与 updatedAt 应有 DEFAULT now()';
  END IF;
  IF (SELECT count(*) FROM pg_constraint
      WHERE conrelid='vi_lnk_judgment_risks'::regclass AND contype='f') <> 2
     OR EXISTS (SELECT 1 FROM pg_constraint
                WHERE conrelid='vi_lnk_judgment_risks'::regclass AND contype='f' AND confdeltype<>'c') THEN
    RAISE EXCEPTION 'vi_lnk_judgment_risks 应有两个级联删除的外键';
  END IF;

  SELECT id INTO STRICT company FROM vi_company_base WHERE code='002078.SZ';
  INSERT INTO vi_judgment_base (company_id,code,title)
  VALUES (company,'TEST-RISK-LINK','关联测试判断') RETURNING id INTO judgment_row;

  -- 风险端删除应级联清理关联
  INSERT INTO vi_risk_base (company_id,code,title)
  VALUES (company,'TEST-RISK-LINK','关联测试风险') RETURNING id INTO risk_row;
  INSERT INTO vi_lnk_judgment_risks (judgment_id,risk_id) VALUES (judgment_row,risk_row);
  IF (SELECT count(*) FROM vi_lnk_judgment_risks WHERE judgment_id=judgment_row AND risk_id=risk_row) <> 1 THEN
    RAISE EXCEPTION 'vi_lnk_judgment_risks 写入失败';
  END IF;
  DELETE FROM vi_risk_base WHERE id=risk_row;
  IF (SELECT count(*) FROM vi_lnk_judgment_risks WHERE judgment_id=judgment_row) <> 0 THEN
    RAISE EXCEPTION 'vi_lnk_judgment_risks 未随风险级联删除';
  END IF;

  -- 判断端删除应级联清理关联
  INSERT INTO vi_risk_base (company_id,code,title)
  VALUES (company,'TEST-RISK-LINK2','关联测试风险二') RETURNING id INTO risk_row;
  INSERT INTO vi_lnk_judgment_risks (judgment_id,risk_id) VALUES (judgment_row,risk_row);
  DELETE FROM vi_judgment_base WHERE id=judgment_row;
  IF (SELECT count(*) FROM vi_lnk_judgment_risks WHERE risk_id=risk_row) <> 0 THEN
    RAISE EXCEPTION 'vi_lnk_judgment_risks 未随假设依据级联删除';
  END IF;

  RAISE NOTICE '假设依据已统一收口：vi_lnk_judgment_risks 存在、旧表名已消失，写入与双向级联删除正常';
END $$;

-- 治理与资本配置：固定四项、公司必填、同公司要素唯一、双轨依据可写入并级联删除，C15 随缺口与依据变化。
DO $$
DECLARE
  company bigint;
  fact_row bigint;
  metric_row bigint;
  gov_row bigint;
  check_status text;
  check_detail text;
BEGIN
  SELECT id INTO STRICT company FROM vi_company_base WHERE code='01698.HK';
  SELECT id INTO fact_row FROM vi_fact_base WHERE company_id=company ORDER BY id LIMIT 1;
  IF fact_row IS NULL THEN
    RAISE EXCEPTION '测试公司缺少定性事实，无法验证治理依据';
  END IF;
  SELECT id INTO metric_row FROM vi_metric_base WHERE company_id=company ORDER BY id LIMIT 1;
  IF metric_row IS NULL THEN
    SELECT id INTO metric_row FROM vi_metric_base ORDER BY id LIMIT 1;
  END IF;
  IF metric_row IS NULL THEN
    RAISE EXCEPTION '缺少指标定义，无法验证治理依据';
  END IF;

  -- 非法要素被拒绝
  BEGIN
    INSERT INTO vi_governance_base (company_id, element, title) VALUES (company, '股东结构', '非法要素');
    RAISE EXCEPTION '非法 element 未被拒绝';
  EXCEPTION WHEN check_violation THEN
    RAISE NOTICE '治理要素取值受控（vi_governance_element_check）';
  END;

  -- 公司为空被拒绝
  BEGIN
    INSERT INTO vi_governance_base (company_id, element, title) VALUES (NULL, '股权治理', '缺公司');
    RAISE EXCEPTION 'company_id 为空未被拒绝';
  EXCEPTION WHEN not_null_violation THEN
    RAISE NOTICE '治理记录必须归属公司（company_id NOT NULL）';
  END;

  -- 清空该公司现有四项（事务末尾回滚），后续唯一性、级联与 C15 都在干净状态下验证
  DELETE FROM vi_governance_base WHERE company_id=company;

  -- 同公司同要素重复被拒绝
  INSERT INTO vi_governance_base (company_id, element, title) VALUES (company, '股权治理', '唯一性测试')
    RETURNING id INTO gov_row;
  BEGIN
    INSERT INTO vi_governance_base (company_id, element, title) VALUES (company, '股权治理', '重复要素');
    RAISE EXCEPTION '同公司重复 element 未被拒绝';
  EXCEPTION WHEN unique_violation THEN
    RAISE NOTICE '同公司同要素唯一（vi_governance_uniq）';
  END;

  -- 双轨依据可写入，删除治理记录后级联清理
  INSERT INTO vi_lnk_governance_qual_basis (governance_id, fact_id) VALUES (gov_row, fact_row);
  INSERT INTO vi_lnk_governance_quant_basis (governance_id, metric_id) VALUES (gov_row, metric_row);
  IF (SELECT count(*) FROM vi_lnk_governance_qual_basis WHERE governance_id=gov_row) <> 1
     OR (SELECT count(*) FROM vi_lnk_governance_quant_basis WHERE governance_id=gov_row) <> 1 THEN
    RAISE EXCEPTION '治理双轨依据写入失败';
  END IF;
  DELETE FROM vi_governance_base WHERE id=gov_row;
  IF (SELECT count(*) FROM vi_lnk_governance_qual_basis WHERE governance_id=gov_row) <> 0
     OR (SELECT count(*) FROM vi_lnk_governance_quant_basis WHERE governance_id=gov_row) <> 0 THEN
    RAISE EXCEPTION '治理双轨依据未随记录级联删除';
  END IF;
  RAISE NOTICE '治理双轨依据写入与级联删除正常';

  -- C15：四项缺失提示，补齐四项但缺依据仍提示，挂接依据后通过
  SELECT result, detail INTO STRICT check_status, check_detail FROM vi_check WHERE company_id=company AND code='C15';
  IF check_status <> '提示' THEN
    RAISE EXCEPTION '四项缺失时 C15 应为提示，实际为 %', check_status;
  END IF;

  INSERT INTO vi_governance_base (company_id, element, title)
  VALUES (company, '股权治理', '测试'), (company, '管理激励', '测试'),
         (company, '资本配置', '测试'), (company, '披露财务', '测试');
  SELECT result, detail INTO STRICT check_status, check_detail FROM vi_check WHERE company_id=company AND code='C15';
  IF check_status <> '提示' OR check_detail NOT LIKE '%缺少 4 项依据%' THEN
    RAISE EXCEPTION '四项齐备但无依据时 C15 应提示缺少 4 项依据，实际为 % / %', check_status, check_detail;
  END IF;

  INSERT INTO vi_lnk_governance_qual_basis (governance_id, fact_id)
  SELECT id, fact_row FROM vi_governance_base WHERE company_id=company;
  SELECT result, detail INTO STRICT check_status, check_detail FROM vi_check WHERE company_id=company AND code='C15';
  IF check_status <> '通过' OR check_detail NOT LIKE '已维护 4 / 4 项%' THEN
    RAISE EXCEPTION '四项齐备且均有依据时 C15 应通过，实际为 % / %', check_status, check_detail;
  END IF;

  -- 删除一项要素后回到提示
  DELETE FROM vi_governance_base WHERE company_id=company AND element='披露财务';
  SELECT result INTO STRICT check_status FROM vi_check WHERE company_id=company AND code='C15';
  IF check_status <> '提示' THEN
    RAISE EXCEPTION '删除一项要素后 C15 应为提示，实际为 %', check_status;
  END IF;

  RAISE NOTICE '治理与资本配置：要素受控、公司必填、同公司要素唯一、双轨依据级联正常；C15 随缺口与依据在提示与通过之间切换';
END $$;

ROLLBACK;
