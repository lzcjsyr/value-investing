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
  moat_status text;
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
  VALUES (company,business,'TEST-G04','G04 test','真实壁垒') RETURNING id INTO moat;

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

  UPDATE vi_moat_base SET verdict='真实壁垒',check_metric='营业收入',check_op='>',check_threshold=0,check_years=1
  WHERE id=moat;
  SELECT check_result INTO STRICT moat_status FROM vi_moat_calc WHERE id=moat;
  SELECT result INTO STRICT check_status FROM vi_check WHERE company_id=company AND code='G04';
  IF moat_status NOT LIKE '已触发%' OR check_status <> '提示' THEN
    RAISE EXCEPTION 'G04 should reject a moat after falsification';
  END IF;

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

ROLLBACK;
