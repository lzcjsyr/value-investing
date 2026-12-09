-- Run with psql after nocobase/backup.sh.
-- 产业链表去历史包袱：stage→name（必填主标题）、participant 降级可空、profit_share→key_scale、
-- 删除 counter（有效双面内容并入 analysis，空洞套话丢弃）。
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL search_path = public;

LOCK TABLE vi_value_chain_base IN ACCESS EXCLUSIVE MODE;

SELECT EXISTS (
  SELECT 1 FROM pg_attribute
  WHERE attrelid = 'vi_value_chain_base'::regclass AND attname = 'stage' AND NOT attisdropped
) AS value_chain_cleanup_pending \gset

\if :value_chain_cleanup_pending

-- 1. 归档快照：迁移前的完整记录，零数据丢失、随时可回溯。
INSERT INTO vi_analysis_legacy_archive (collection, record_id, snapshot)
SELECT 'vi_value_chain_before_20261208f', b.id, to_jsonb(b)
FROM vi_value_chain_base b
ON CONFLICT (collection, record_id) DO NOTHING;

-- 2. 前置校验：环节名称与分析正文必须齐全，否则中断。
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM vi_value_chain_base
             WHERE stage IS NULL OR btrim(stage, E' \t\r\n　') = '') THEN
    RAISE EXCEPTION '存在空的环节名称，无法迁移';
  END IF;
  IF EXISTS (SELECT 1 FROM vi_value_chain_base
             WHERE analysis IS NULL OR btrim(analysis, E' \t\r\n　') = '') THEN
    RAISE EXCEPTION '存在空的交易与议价分析，无法合并反面证据';
  END IF;
END $$;

-- 3. 合并反面证据到分析：逐条审阅后，有实质投研价值的制约/双面性单独成段并入末尾；
--    纯凑数套话（政策也可能再次刺激消费、政策执行节奏与碳价不确定）直接丢弃。
WITH merged(id, paragraph) AS (
  VALUES
    (398, '拖欠分包并非没有代价：农民工工资支付等监管与社会成本会随之而来，供应链压力过大时还会影响履约与质量；这部分“免费融资”迟早要还（J-WC 反方）。'),
    (399, '但建材涨价时固定总价合同会挤压毛利；钢结构龙头的规模与自动化也在提升其议价力。'),
    (400, '不过央企债权在化债中优先级较高，政府债权的最终损失可能不大，主要损失的是时间价值（J-WC 正方）。'),
    (401, '管理层认为风险房企的计提高峰已过（J-IMP）。'),
    (402, '风险在于产业投资有周期（光伏、锂电产能过剩），部分业主是民企，付款风险并不低；中铁、铁建、中冶、电建也在抢这块（V8）。'),
    (403, '若核心城市房价继续下跌，2021—2023 年拿的高价地会持续计提（J-IMP）。'),
    (407, '但政策目标不一定与股东回报一致：稳增长任务、保交楼、化债配合（J-PAYOUT 反方）。'),
    (386, '浆价下行时，外购浆的同行成本下降更快，自制浆的相对优势收窄（M1 反方）；它是浆价的定价者，浆价越低，外购浆同业的成本越低，太阳纸业的相对优势越小。'),
    (387, '但林地扩张要时间，自有木片目前占比仍低，老挝还有政策与汇率风险。'),
    (388, '反过来说，废纸价格下跌时废纸系同业的成本下降，木浆系的优势就会减弱（M4 反方）。'),
    (389, '煤价上涨仍会推高山东基地的能源成本。'),
    (390, '高端牛卡客户（品牌饮料、家电）认证后较稳定，订单黏性更高。'),
    (391, '卖方认为文化纸 2027 年起暂无明确新增产能，扩产周期步入尾声。'),
    (392, '全球浆企可把产能切换到溶解浆（巴西 Bracell 2026 年转产 60 万吨），压低溶解浆价格。'),
    (431, '新产能 2027—2028 年释放后价格会回落；长鑫、长江存储扩产也会增加国内供给。'),
    (432, '自研芯片若成功，还能把一部分供应商利润收回，削弱双寡头的议价力。'),
    (433, '电池价格过去两年持续下降，供应商的议价力被行业价格战削弱。'),
    (434, '门店扩张过快会拖累费用率（2025 年四季度生态费用率 17.4%）。'),
    (435, '高端用户更看重体验，价格敏感度低，是相对稳定的一层需求。'),
    (436, '谷歌政策或监管变化会影响境外收入。'),
    (574, '上游也有重新集中的力量：取消独家后可以多平台授权，三大唱片借 AI 授权规则争取更高分成，“抖汽互通”让版权方有动力授权给汽水（能否改变结构见 M1 反方）。'),
    (577, '但抖音不提供完整收听与收藏体验，重复收听仍发生在音乐 App；版权方也需要腾讯音乐的付费分成。'),
    (578, '流量也开始不够用：2026 年一季度销售费用 +36%，并向字节等渠道买量（M4 反方）。'),
    (575, '超级会员稳定、ARPPU 仍在升（11.9 元），说明核心层还在接受定价。'),
    (576, '公司在推激励广告与广告会员模式，以弥补流量下降。'),
    (582, '演出与经纪毛利率低、季度波动大，票务和场馆也不在腾讯音乐手里。'),
    (583, '版权保护加强（打击 AI 翻唱侵权）则对正版平台有利。'),
    (376, '六库联调能把一部分来水波动熨平（M3），上游新建水库也增加了全流域的调节能力。'),
    (377, '注入的定价与时机由控股股东主导，是少数股东要看住的环节（伪壁垒 M7、J-CAPEX）。'),
    (378, '但电网的调度与外送通道安排决定能送出多少电；受电省份希望多用本地电源时，外来电的份额会被挤压。'),
    (379, '2026 年上半年云川、川云平均电价同比基本持平（华泰），三峡、葛洲坝电价也不随市场变动。'),
    (384, '新能源与抽蓄的回报率低于存量水电，规模越大，整体回报越被摊薄（J-CAPEX）。'),
    (383, '政策方向是让水电的调节价值与绿色价值单独定价（辅助服务、绿证），对水电是增量。')
)
UPDATE vi_value_chain_base b
SET analysis = btrim(b.analysis, E' \t\r\n　') || E'\n\n' || m.paragraph
FROM merged m
WHERE b.id = m.id AND b.counter IS NOT NULL;

-- 4. 清理参与方概况里与环节名称重复的冒号前缀。
WITH cleaned(id, participant) AS (
  VALUES
    (377, '东方电气、哈尔滨电气等；新电站由控股股东三峡集团建设'),
    (386, '进口针叶浆、阔叶浆（Suzano 等全球浆厂）与国内商品浆'),
    (387, '国内木片市场、老挝自有林地'),
    (389, '煤、电、烧碱'),
    (431, '三星、SK 海力士、美光、长鑫、长江存储'),
    (432, '高通、联发科；自研玄戒'),
    (433, '宁德时代、比亚迪弗迪等'),
    (574, '环球、索尼、华纳；杰威尔、华研、太合、滚石、摩登天空；独立音乐人；音著协'),
    (582, '场馆、票务平台、艺人经纪（SM 娱乐、Black Label、太合等）')
)
UPDATE vi_value_chain_base b
SET participant = c.participant
FROM cleaned c
WHERE b.id = c.id;

-- 5. DDL：先卸视图，再改列，最后重建视图与写入触发器。
CREATE TEMP TABLE value_chain_view_access ON COMMIT DROP AS
SELECT relowner, relacl FROM pg_class WHERE oid = 'vi_value_chain'::regclass;

DROP VIEW vi_value_chain;

ALTER TABLE vi_value_chain_base RENAME COLUMN stage TO name;
ALTER TABLE vi_value_chain_base RENAME COLUMN profit_share TO key_scale;
ALTER TABLE vi_value_chain_base ALTER COLUMN name SET NOT NULL;
ALTER TABLE vi_value_chain_base ALTER COLUMN participant DROP NOT NULL;
ALTER TABLE vi_value_chain_base DROP COLUMN counter;

COMMENT ON TABLE vi_value_chain_base IS '纵向产业链：沿交易链与外生力量追踪外部议价及利润分配；引用【定性事实】【业务分部】；被【关键企业】引用。上游、下游以衔接节点连到公司；监管与互补方可挂在受影响的节点。区分直接交易与间接瓶颈，在交易分析中记录议价双面性，用趋势标明边际变化。';

COMMENT ON COLUMN vi_value_chain_base.name IS '环节名称：用两至八字简明标记该交易环节或外生力量名称';

COMMENT ON COLUMN vi_value_chain_base.participant IS '参与方概况：概括该环节主要参与主体类型，重点个体另记于关键企业';

COMMENT ON COLUMN vi_value_chain_base.key_scale IS '关键量级 / 占比：写明对本公司的关键数字、单位及口径，缺失时留空';

COMMENT ON COLUMN vi_value_chain_base.analysis IS '交易与议价分析：客观分析交易结构、议价双面性及对财报的传导机制';

CREATE OR REPLACE FUNCTION vi_value_chain_parent_guard() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  ancestor vi_value_chain_base%ROWTYPE;
  next_id bigint;
  visited bigint[] := ARRAY[NEW.id];
BEGIN
  IF NEW.name IS NULL OR btrim(NEW.name, E' \t\r\n　') = '' THEN
    RAISE EXCEPTION USING ERRCODE = '23502', MESSAGE = '产业链环节名称不能为空';
  END IF;
  IF btrim(NEW.key_scale, E' \t\r\n　') IN ('', '—', '-') THEN
    NEW.key_scale := NULL;
  END IF;
  IF btrim(NEW.participant, E' \t\r\n　') IN ('', '—', '-') THEN
    NEW.participant := NULL;
  END IF;
  IF TG_OP = 'UPDATE' THEN
    IF ROW(NEW.company_id, NEW.business_id, NEW.position, NEW.parent_id)
       IS NOT DISTINCT FROM ROW(OLD.company_id, OLD.business_id, OLD.position, OLD.parent_id) THEN
      RETURN NEW;
    END IF;
    IF NEW.position IS DISTINCT FROM OLD.position AND EXISTS (
      SELECT 1 FROM vi_value_chain_base
      WHERE parent_id = NEW.id AND position IN ('上游','下游') AND position <> NEW.position
    ) THEN
      RAISE EXCEPTION USING ERRCODE = '23514', MESSAGE = '产业链衔接节点与交易方向不一致';
    END IF;
  END IF;

  next_id := NEW.parent_id;
  WHILE next_id IS NOT NULL LOOP
    IF next_id = ANY(visited) THEN
      RAISE EXCEPTION USING ERRCODE = '23514', MESSAGE = '产业链衔接节点不能形成循环';
    END IF;
    -- Lock ancestors through commit so concurrent edge writes cannot create a cycle.
    SELECT * INTO ancestor FROM vi_value_chain_base WHERE id = next_id FOR NO KEY UPDATE;
    IF NOT FOUND OR ROW(ancestor.company_id, ancestor.business_id)
        IS DISTINCT FROM ROW(NEW.company_id, NEW.business_id) THEN
      RAISE EXCEPTION USING ERRCODE = '23503', MESSAGE = '产业链衔接节点必须属于同一公司与业务';
    END IF;
    IF next_id = NEW.parent_id AND NEW.position IN ('上游','下游') AND ancestor.position <> NEW.position THEN
      RAISE EXCEPTION USING ERRCODE = '23514', MESSAGE = '产业链衔接节点与交易方向不一致';
    END IF;
    visited := array_append(visited, next_id);
    next_id := ancestor.parent_id;
  END LOOP;
  RETURN NEW;
END $$;

CREATE VIEW vi_value_chain AS
SELECT b.id,
       b.position,
       b.name,
       b.participant,
       b.trend,
       b.key_scale,
       b.analysis,
       b.company_id,
       b.updated_at,
       b.business_id,
       b.parent_id
FROM vi_value_chain_base b;

COMMENT ON VIEW vi_value_chain IS '纵向产业链（界面视图：输入列＋自动计算列）';

COMMENT ON COLUMN vi_value_chain.position IS '方向：区分交易链、监管规则和互补生态';

COMMENT ON COLUMN vi_value_chain.name IS '环节名称：用两至八字简明标记该交易环节或外生力量名称';

COMMENT ON COLUMN vi_value_chain.participant IS '参与方概况：概括该环节主要参与主体类型，重点个体另记于关键企业';

COMMENT ON COLUMN vi_value_chain.trend IS '变化方向：以公司为主语判断未来的影响方向';

COMMENT ON COLUMN vi_value_chain.key_scale IS '关键量级 / 占比：写明对本公司的关键数字、单位及口径，缺失时留空';

COMMENT ON COLUMN vi_value_chain.analysis IS '交易与议价分析：客观分析交易结构、议价双面性及对财报的传导机制';

COMMENT ON COLUMN vi_value_chain.company_id IS '公司：指定记录的归属公司，供页面筛选与关系校验';

COMMENT ON COLUMN vi_value_chain.business_id IS '所属业务：关联同公司的业务，供产业地图分业务展示';

COMMENT ON COLUMN vi_value_chain.parent_id IS '衔接节点：选择同业务更靠近公司的一环，留空直接连到公司';

CREATE OR REPLACE FUNCTION vi_value_chain_dml() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO vi_value_chain_base (position, name, participant, trend, key_scale, analysis, company_id, business_id, parent_id) VALUES (NEW.position, NEW.name, NEW.participant, NEW.trend, NEW.key_scale, NEW.analysis, NEW.company_id, NEW.business_id, NEW.parent_id) RETURNING id INTO NEW.id;
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    UPDATE vi_value_chain_base SET position = NEW.position, name = NEW.name, participant = NEW.participant, trend = NEW.trend, key_scale = NEW.key_scale, analysis = NEW.analysis, company_id = NEW.company_id, business_id = NEW.business_id, parent_id = NEW.parent_id WHERE id = OLD.id;
    RETURN NEW;
  ELSE
    DELETE FROM vi_value_chain_base WHERE id = OLD.id;
    RETURN OLD;
  END IF;
END $$;

CREATE TRIGGER vi_value_chain_dml INSTEAD OF INSERT OR UPDATE OR DELETE ON vi_value_chain FOR EACH ROW EXECUTE FUNCTION vi_value_chain_dml();

DO $$
DECLARE
  saved_access record;
  privilege record;
  grantee_name text;
BEGIN
  SELECT * INTO STRICT saved_access FROM value_chain_view_access;
  EXECUTE format('ALTER VIEW vi_value_chain OWNER TO %I', pg_get_userbyid(saved_access.relowner));

  -- Drop any grants inherited from the migration role's default privileges.
  FOR privilege IN
    SELECT DISTINCT grant_entry.grantee
    FROM pg_class c CROSS JOIN LATERAL aclexplode(c.relacl) grant_entry
    WHERE c.oid = 'vi_value_chain'::regclass AND grant_entry.grantee <> saved_access.relowner
  LOOP
    grantee_name := CASE WHEN privilege.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(privilege.grantee)) END;
    EXECUTE format('REVOKE ALL ON vi_value_chain FROM %s', grantee_name);
  END LOOP;

  FOR privilege IN
    SELECT * FROM aclexplode(saved_access.relacl) WHERE grantee <> saved_access.relowner
  LOOP
    grantee_name := CASE WHEN privilege.grantee = 0 THEN 'PUBLIC' ELSE quote_ident(pg_get_userbyid(privilege.grantee)) END;
    EXECUTE format('GRANT %s ON vi_value_chain TO %s%s', privilege.privilege_type, grantee_name,
      CASE WHEN privilege.is_grantable THEN ' WITH GRANT OPTION' ELSE '' END);
  END LOOP;
END $$;

\else
\echo '产业链字段已经清理，跳过。'
\endif
COMMIT;
