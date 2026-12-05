BEGIN;
INSERT INTO vi_business_base(company_id,code,name,boundary,asset_boundary,sort)
VALUES ((SELECT id FROM vi_company_base WHERE code='01810.HK'),'S1','智能手机','手机硬件销售；互联网服务收入和利润归 S3，自研芯片等创新业务归 S5。','经营设备、品牌与渠道对盈利的贡献包含在业务价值中；经营所需现金由 C5 集团统一扣除，集团现金及投资不放进分部价值。',1)
ON CONFLICT (company_id,code) DO UPDATE SET asset_boundary=coalesce(vi_business_base.asset_boundary,EXCLUDED.asset_boundary);

INSERT INTO vi_business_base(company_id,code,name,boundary,asset_boundary,sort)
VALUES ((SELECT id FROM vi_company_base WHERE code='01810.HK'),'S2','AIoT 与生活消费产品','IoT 与生活消费产品，含其他相关业务；生态链公司的股权投资归资产项目 C8，不重复作为自营业务。','服务经营的设备、渠道与品牌包含在业务价值中；对外股权持仓在 C8 单独计价，经营所需现金在 C5 统一处理。',2)
ON CONFLICT (company_id,code) DO UPDATE SET asset_boundary=coalesce(vi_business_base.asset_boundary,EXCLUDED.asset_boundary);

INSERT INTO vi_business_base(company_id,code,name,boundary,asset_boundary,sort)
VALUES ((SELECT id FROM vi_company_base WHERE code='01810.HK'),'S3','互联网服务','设备用户的广告、游戏及其他互联网服务变现；硬件收入归 S1、S2。','用户、账户、软件及相关经营资产的贡献包含在盈利估值中，不另加用户或生态溢价；集团现金与投资另算。',3)
ON CONFLICT (company_id,code) DO UPDATE SET asset_boundary=coalesce(vi_business_base.asset_boundary,EXCLUDED.asset_boundary);

INSERT INTO vi_business_base(company_id,code,name,boundary,asset_boundary,sort)
VALUES ((SELECT id FROM vi_company_base WHERE code='01810.HK'),'S4','智能电动汽车','汽车及相关服务，不含 AI、大模型、芯片与机器人；延续 J-EV-SPLIT 的估算拆分。','汽车工厂及生产设施的经营贡献包含在稳态盈利与期间现金流中，不再按账面固定资产加计；资本开支沿用原假设。',4)
ON CONFLICT (company_id,code) DO UPDATE SET asset_boundary=coalesce(vi_business_base.asset_boundary,EXCLUDED.asset_boundary);

INSERT INTO vi_business_base(company_id,code,name,boundary,asset_boundary,sort)
VALUES ((SELECT id FROM vi_company_base WHERE code='01810.HK'),'S5','AI、芯片与机器人','沿用现有估值分组，暂合并大模型、芯片与机器人；三者商业化路径不同，披露足够后可继续拆分。','直接估值沿用既有整体口径；未来投入及集团现金支持的重叠问题保留在 M8/J-AI，不因本次结构调整视作已解决。',5)
ON CONFLICT (company_id,code) DO UPDATE SET asset_boundary=coalesce(vi_business_base.asset_boundary,EXCLUDED.asset_boundary);

INSERT INTO vi_lnk_biz_model_facts(biz_model_id,fact_id,"createdAt","updatedAt")
SELECT DISTINCT canvas.id,f.id,now(),now() FROM (VALUES ('E1','B1','2026 年二季度手机出货'),('E1','B1','2026 年二季度中国大陆：'),('E1','B1','AIoT 连接设备'),('E1','B2','小米之家：'),('E1','B2','全球月活（12 月）'),('E1','B2','互联网服务：'),('E1','B3','2025 年 IoT 收入'),('E1','B3','2026 年二季度 IoT'),('E1','B3','互联网服务：'),('E1','B3','2025 年广告收入'),('E1','B4','生态营业费用率'),('E1','B4','2026 年上半年分业务：'),('E1','B4','存储成本：'),('E1','B5','2025 年研发'),('E1','B5','2026 年上半年资本开支'),('S4','B1','新一代 SU7'),('S4','B2','小米之家：'),('S4','B2','新一代 SU7'),('S4','B3','2025 年交付'),('S4','B3','2026 年二季度汽车及 AI'),('S4','B4','汽车及 AI 分部经营开支：'),('S4','B4','2026 年分部转亏'),('S4','B5','2026 年上半年资本开支')) e(business_code,canvas_code,fact_prefix)
JOIN vi_business_base b ON b.company_id=(SELECT id FROM vi_company_base WHERE code='01810.HK') AND b.code=e.business_code
JOIN vi_biz_model_base canvas ON canvas.business_id=b.id AND canvas.code=e.canvas_code
JOIN vi_fact_base f ON f.company_id=canvas.company_id AND f.title LIKE e.fact_prefix||'%'
ON CONFLICT DO NOTHING;

INSERT INTO vi_change_log_base(company_id,change_date,title,target,old_value,new_value,reason,basis,verification)
SELECT (SELECT id FROM vi_company_base WHERE code='01810.HK'),'2026-10-26','打通多业务商业模式与业务／资产估值','业务分部、商业模式、经营分部估值、资产估值与调整',
'集团九项画布与分部估值没有业务关联；固定资产只能通过其他调整表达。',
'五块业务身份连接分业务画布和三情景估值；现金、投资与负债独立汇总；经营固定资产登记为已含业务估值，不重复加计。',
'按用户要求区分业务估值和资产估值，并明确共享费用、经营资产与未来投入的边界。',
'沿用已有事实与估值输入；不新增资产公允价值，也不裁决 M8／J-AI 的资金口径争议。',
'隔离迁移与空库重建通过；原三情景估值不变；独立固定资产、情景覆盖、缺失金额与重复计价边界已验证。'
WHERE NOT EXISTS(SELECT 1 FROM vi_change_log_base WHERE company_id=(SELECT id FROM vi_company_base WHERE code='01810.HK') AND title='打通多业务商业模式与业务／资产估值');
COMMIT;
