-- 小米保留生态与汽车两张画布，腾讯音乐保留平台画布。业务主键继续供估值使用。
BEGIN;

CREATE TEMP TABLE canvas_companies ON COMMIT DROP AS
SELECT c.id, c.code FROM vi_company_base c
WHERE (c.code = '01810.HK' AND EXISTS (
  SELECT 1 FROM vi_biz_model_base x LEFT JOIN vi_business_base b ON b.id = x.business_id
  WHERE x.company_id = c.id AND (x.business_id IS NULL OR b.code IN ('S1','S2','S3','S5'))
)) OR (c.code = '01698.HK' AND EXISTS (
  SELECT 1 FROM vi_biz_model_base x WHERE x.company_id = c.id AND x.business_id IS NULL
));

INSERT INTO vi_business_base (company_id,code,name,boundary,asset_boundary,sort,capital_basis)
SELECT id,'E1','手机 × AIoT',
  '包括智能手机、IoT 与生活消费产品、互联网服务和本分部其他相关业务。',
  '共享品牌、新零售、账户和操作系统。经营投入包括硬件库存、采购、产品研发和渠道建设。',0,'企业'
FROM canvas_companies WHERE code='01810.HK' ON CONFLICT (company_id,code) DO NOTHING;

UPDATE vi_business_base b
SET name = '手机 × AIoT',
    boundary = '包括智能手机、IoT 与生活消费产品、互联网服务和本分部其他相关业务。',
    asset_boundary = '共享品牌、新零售、账户和操作系统。经营投入包括硬件库存、采购、产品研发和渠道建设。'
FROM canvas_companies c WHERE c.id=b.company_id AND c.code='01810.HK' AND b.code='E1';

UPDATE vi_business_base b
SET boundary = '包括 QQ 音乐、酷狗、酷我、全民 K 歌和喜马拉雅等。按会员服务、营销及消费服务、社交娱乐及其他理解变现。'
FROM canvas_companies c WHERE c.id=b.company_id AND c.code='01698.HK' AND b.code='B1';

-- 复用已有九宫格记录的主键；若已存在目标项，原记录的证据通过下方关联迁移。
UPDATE vi_biz_model_base x SET business_id=b.id
FROM canvas_companies c JOIN vi_business_base b ON b.company_id=c.id
 AND b.code=CASE c.code WHEN '01810.HK' THEN 'E1' ELSE 'B1' END
WHERE x.company_id=c.id AND x.business_id IS NULL
AND NOT EXISTS (SELECT 1 FROM vi_biz_model_base y WHERE y.company_id=c.id AND y.business_id=b.id AND y.code=x.code);

CREATE TEMP TABLE canvas_copy ON COMMIT DROP AS
SELECT x.id AS old_id, y.id AS new_id
FROM canvas_companies c JOIN vi_biz_model_base x ON x.company_id = c.id
LEFT JOIN vi_business_base origin ON origin.id=x.business_id
JOIN vi_business_base dest ON dest.company_id=c.id AND dest.code=CASE c.code WHEN '01810.HK' THEN 'E1' ELSE 'B1' END
JOIN vi_biz_model_base y ON y.company_id=c.id AND y.business_id=dest.id AND y.code=x.code
WHERE x.business_id IS NULL OR
  (c.code='01810.HK' AND (origin.code IN ('S1','S2','S3') OR (origin.code='S5' AND x.code IN ('B6','B7'))));

INSERT INTO vi_lnk_biz_model_facts (biz_model_id,fact_id,"createdAt","updatedAt")
SELECT DISTINCT c.new_id,l.fact_id,now(),now() FROM canvas_copy c JOIN vi_lnk_biz_model_facts l ON l.biz_model_id=c.old_id
ON CONFLICT DO NOTHING;
INSERT INTO vi_lnk_biz_model_basis_metrics (biz_model_id,metric_id,"createdAt","updatedAt")
SELECT DISTINCT c.new_id,l.metric_id,now(),now() FROM canvas_copy c JOIN vi_lnk_biz_model_basis_metrics l ON l.biz_model_id=c.old_id
ON CONFLICT DO NOTHING;

WITH content(company_code,business_code,code,title,body,review) AS (VALUES
  ('01810.HK','E1','B1','设备用户与互联网服务付费方','手机覆盖入门至旗舰用户。IoT 面向个人设备和家庭消费场景。互联网服务的使用者是设备用户，广告主、游戏用户和其他服务客户承担不同类型的付费。',NULL),
  ('01810.HK','E1','B2','硬件体验与跨设备协同','手机靠价格、影像、性能和品牌分层竞争。IoT 通过跨设备连接提供家庭和个人使用场景。账号与系统把设备使用延伸到互联网服务。','用复购、使用频率和实际变现检验协同。'),
  ('01810.HK','E1','B3','电商、新零售和海外渠道','手机和 IoT 共用电商和品牌零售，包括小米商城、第三方平台、小米之家及海外合作渠道。操作系统和设备入口承担互联网服务触达。','跟踪开店后销售效率和渠道费用。'),
  ('01810.HK','E1','B4','从设备销售到持续使用','硬件销售形成设备用户。账户、操作系统和米家延续用户关系，服务收入随活跃度、变现能力和地区组合变化。','结合活跃用户和单用户变现观察，分开跟踪硬件当期出货。'),
  ('01810.HK','E1','B5','硬件销售与互联网变现','智能手机：出货量 × 平均售价。结合产品组合和硬件毛利率看利润。
IoT 与生活消费产品：按品类加总销售收入，观察品类结构、大家电毛利和复购。
互联网服务：由活跃用户和单用户变现驱动，分别跟踪广告与游戏表现。
其他相关业务：按同一报表口径单列，用于对账分部总收入。','收入结构、出货量、售价和单用户变现引用定量指标。'),
  ('01810.HK','E1','B6','品牌、账户、系统与设备基础','品牌、零售、账户和澎湃 OS 是共享资源。自研芯片和 AI 在现阶段重点跟踪对终端体验、系统能力和成本的贡献。','用研发投入、使用场景和可验证的商业化进展复核。'),
  ('01810.HK','E1','B7','产品研发、硬件交付与软件运营','产品定义、供应链和质量管理支撑手机与 IoT 交付。系统和互联网团队维护用户体验，运营广告、游戏与其他服务。',NULL),
  ('01810.HK','E1','B8','器件供应、系统生态与渠道伙伴','关键合作方包括芯片、存储和屏幕供应商，影像和系统伙伴、电商平台、运营商及 IoT 生态链制造伙伴。','跟踪关键器件成本和供应替代。'),
  ('01810.HK','E1','B9','硬件毛利与服务毛利共同覆盖费用','分别跟踪手机、IoT、互联网和其他相关业务毛利，再扣研发、销售与管理费用。预测分业务经营利润时，沿用 J-OPEX 的共享费用分摊。设备采购、库存和渠道投入影响现金循环。','观察器件和品类组合变化，也看共享费用增长与硬件、服务毛利的匹配。'),
  ('01810.HK','S4','B1','汽车消费用户','覆盖轿车、SUV 等新能源车用户。需求可按家庭场景、性能与智能体验、价格带观察。','关注订单结构、交付转化和用户来源。'),
  ('01810.HK','S4','B2','整车产品与智能体验','整车性能、安全、设计和车内体验决定购车价值。品牌和系统能力可与手机、家居协同，汽车竞争力还取决于制造与服务质量。',NULL),
  ('01810.HK','S4','B3','销售、交付与服务网络','通过汽车门店与线上入口获客，专门的交付和服务网络支撑履约。集团品牌可带来初始认知。','看门店与交付能力是否匹配订单规模。'),
  ('01810.HK','S4','B4','从下单、交付到车辆使用','购车后通过维修保养、软件更新与服务维系关系。交付等待、使用体验和售后网络影响口碑。',NULL),
  ('01810.HK','S4','B5','整车交付与相关服务','新能源汽车：收入由交付量和平均售价驱动。售价受车型结构、配置和促销影响。
售后服务：在车辆使用周期产生。季报将这部分与 AI 等收入一并计入创新分部的其他相关业务。','对账时引用单独披露的新能源汽车收入。'),
  ('01810.HK','S4','B6','车型、制造设施与供应链组织','产品研发、工厂、产线和制造组织支撑规模交付。集团品牌及系统研发可支持车型体验。',NULL),
  ('01810.HK','S4','B7','研发、制造、交付和售后','汽车研发、量产、质量管理、交付和售后贯穿车辆生命周期。工厂、产能利用率、存货和供应商结算影响经营现金流。',NULL),
  ('01810.HK','S4','B8','电池与整车供应链','动力电池、关键零部件和渠道服务伙伴影响车型成本与交付。','跟踪供应集中度与产能爬坡约束。'),
  ('01810.HK','S4','B9','单车经济性与产能利用率','汽车售价扣除物料、制造和履约成本形成毛利，再覆盖汽车研发、渠道与服务费用。跟踪固定投入、工厂资本开支和营运资本。','披露的分部毛利包含 AI 等创新业务。独立汽车利润估算沿用 J-EV-SPLIT。'),
  ('01698.HK','B1','B1','听众、广告主与演出消费用户','听众包括大众订阅用户、超级会员和免费用户。广告主为流量付费，演出与周边客户为现场体验或艺人 IP 付费，直播打赏来自社交娱乐用户。',NULL),
  ('01698.HK','B1','B2','正版曲库、多端体验与粉丝权益','QQ 音乐、酷狗和酷我覆盖不同听众。曲库、推荐和多设备播放支撑日常使用，演出与周边、超级会员权益和长音频扩展消费场景。',NULL),
  ('01698.HK','B1','B3','平台分发与腾讯生态入口','通过应用商店、腾讯生态、手机与车机入口触达听众，演出和周边还通过线下渠道交付。','跟踪可获得的渠道流量和实际获客成本。'),
  ('01698.HK','B1','B4','用内容与权益维系活跃和续订','歌单、收藏、推荐、会员权益和粉丝活动维系用户关系。音乐及长音频的活跃和续订情况需采用可比口径观察。','续费率与付费墙比例按已核验口径使用。'),
  ('01698.HK','B1','B5','会员、营销消费与社交娱乐','会员服务：由付费用户、会员价格和权益组合驱动，披露口径包含音乐及长音频会员。
营销及消费服务：广告由流量、填充和价格驱动，演出与周边取决于规模、客单价与艺人合作。
社交娱乐及其他：虚拟礼物及互动服务与活跃度、付费强度和平台分成有关。','用已披露的分项收入对账，复核并表口径与收入结构。'),
  ('01698.HK','B1','B6','版权、内容、用户与推荐能力','曲库授权、自制内容、艺人合作、平台用户和推荐能力支撑多种变现方式。长音频内容随喜马拉雅并入平台范围。','自制内容播放份额和版权成本用可核验材料跟踪。'),
  ('01698.HK','B1','B7','版权续约、产品运营与 IP 变现','采购和续约版权，运营推荐、会员权益、音乐和长音频内容，并通过艺人合作组织演出和周边。',NULL),
  ('01698.HK','B1','B8','版权方、艺人与流量伙伴','主要合作涉及唱片公司、独立版权方、艺人、演出服务商和腾讯生态。重点跟踪版权条款、供给稳定性与平台议价权。',NULL),
  ('01698.HK','B1','B9','内容与交付成本决定现金留存','版权和内容、主播分成、演出、商品与渠道成本随业务组合变化。会员预收和结算周期影响营运资本。演出、周边与长音频的成本结构单独跟踪。','毛利率变化先区分业务组合和内容采购成本，再检查正常化利润率。')
)
UPDATE vi_biz_model_base x SET title=v.title,content=v.body,metric=NULL,trend=v.review
FROM content v JOIN canvas_companies c ON c.code=v.company_code
JOIN vi_business_base b ON b.company_id=c.id AND b.code=v.business_code
WHERE x.company_id=c.id AND x.business_id=b.id AND x.code=v.code;

INSERT INTO vi_lnk_biz_model_basis_metrics (biz_model_id,metric_id,"createdAt","updatedAt")
SELECT x.id,m.id,now(),now()
FROM (VALUES
  ('01810.HK','E1','B5','D004'), ('01810.HK','E1','B5','D005'),
  ('01810.HK','E1','B5','D006'), ('01810.HK','E1','B5','D012'),
  ('01810.HK','E1','B5','D015'), ('01810.HK','E1','B5','D023'),
  ('01810.HK','S4','B5','D016'), ('01810.HK','S4','B5','D017'),
  ('01810.HK','S4','B9','D014'), ('01810.HK','S4','B9','D018'),
  ('01698.HK','B1','B5','D003'), ('01698.HK','B1','B5','D004'), ('01698.HK','B1','B5','D005')
) v(company_code,business_code,element_code,metric_code)
JOIN canvas_companies c ON c.code=v.company_code
JOIN vi_business_base b ON b.company_id=c.id AND b.code=v.business_code
JOIN vi_biz_model_base x ON x.business_id=b.id AND x.code=v.element_code
JOIN vi_metric_base m ON m.company_id=c.id AND m.code=c.code || '.' || v.metric_code
ON CONFLICT DO NOTHING;

INSERT INTO vi_lnk_biz_model_facts (biz_model_id,fact_id,"createdAt","updatedAt")
SELECT x.id,f.id,now(),now()
FROM (VALUES ('B5','三季度并表与收入组合'), ('B5','并表与收入贡献'), ('B9','三季度并表与收入组合')) v(element_code,fact_title)
JOIN canvas_companies c ON c.code='01698.HK'
JOIN vi_business_base b ON b.company_id=c.id AND b.code='B1'
JOIN vi_biz_model_base x ON x.business_id=b.id AND x.code=v.element_code
JOIN vi_fact_base f ON f.company_id=c.id AND f.title=v.fact_title
ON CONFLICT DO NOTHING;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM canvas_companies c
    CROSS JOIN LATERAL unnest(CASE c.code WHEN '01810.HK' THEN ARRAY['E1','S4'] ELSE ARRAY['B1'] END) k(code)
    WHERE (SELECT count(DISTINCT x.element) FROM vi_biz_model_base x JOIN vi_business_base b ON b.id=x.business_id
           WHERE x.company_id=c.id AND b.code=k.code) <> 9
  ) THEN RAISE EXCEPTION '目标画布未凑齐九项，取消清理旧行'; END IF;
END $$;

DELETE FROM vi_biz_model_base x USING canvas_companies c
WHERE x.company_id=c.id AND (
  x.business_id IS NULL OR
  (c.code='01810.HK' AND EXISTS (
    SELECT 1 FROM vi_business_base b WHERE b.id=x.business_id AND b.code IN ('S1','S2','S3','S5')
  ))
);

-- 旧集团画布混用了整车、集团融资与业务经营依据。已随原始事实和指标保留，清理画布内的错位引用。
DELETE FROM vi_lnk_biz_model_facts l USING vi_biz_model_base x, vi_business_base b, vi_company_base c, vi_fact_base f
WHERE x.id=l.biz_model_id AND b.id=x.business_id AND c.id=x.company_id AND f.id=l.fact_id AND (
    (c.code='01810.HK' AND b.code='E1' AND f.title IN (
        '锁单用户结构','2026 年交付目标与门店','2026 年分部转亏','2026 年回购进展','现金储备口径与可换股债券','对外投资构成'))
 OR (c.code='01810.HK' AND b.code='E1' AND x.code='B8' AND f.title='AI 投入计划')
 OR (c.code='01810.HK' AND b.code='S4' AND x.code='B5' AND f.title IN ('2026 年分部转亏','单车利润估计分歧','整车厂毛利率（2026 年上半年）'))
 OR (c.code='01698.HK' AND b.code='B1' AND x.code IN ('B5','B9') AND f.title IN ('三家平台对比','续费率与付费墙'))
 OR (c.code='01698.HK' AND b.code='B1' AND x.code='B6' AND f.title='持股构成')
);

DELETE FROM vi_lnk_biz_model_basis_metrics l USING vi_biz_model_base x, vi_business_base b, vi_company_base c, vi_metric_base m
WHERE x.id=l.biz_model_id AND b.id=x.business_id AND c.id=x.company_id AND m.id=l.metric_id AND (
    (c.code='01810.HK' AND b.code='E1' AND m.name IN (
        '智能电动汽车及AI分部收入','汽车ASP','汽车交付量','汽车及AI分部毛利率','汽车及AI分部经营损益',
        '归母净利润','经调整净利润','营业收入','毛利率','借款','现金储备'))
 OR (c.code='01810.HK' AND b.code='S4' AND x.code='B5' AND m.name LIKE '同业毛利率：%')
 OR (c.code='01698.HK' AND b.code='B1' AND x.code='B6' AND m.name='对外上市股权（公允价值）')
 OR (c.code='01698.HK' AND b.code='B1' AND x.code='B9' AND m.name IN ('归母净资产','带息负债（借款＋票据＋租赁）','现金、定期存款和短期投资'))
);

-- 将已披露的分部转亏放到成本判断中，保留汽车及 AI 分部的原始口径。
INSERT INTO vi_lnk_biz_model_facts (biz_model_id,fact_id,"createdAt","updatedAt")
SELECT x.id,f.id,now(),now()
FROM vi_company_base c JOIN vi_business_base b ON b.company_id=c.id AND b.code='S4'
JOIN vi_biz_model_base x ON x.business_id=b.id AND x.code='B9'
JOIN vi_fact_base f ON f.company_id=c.id AND f.title='2026 年分部转亏'
WHERE c.code='01810.HK'
ON CONFLICT DO NOTHING;

COMMIT;
