"""小米业务身份、分业务画布与资产边界；同时用于在线增量迁移和空库种子。"""
from pathlib import Path

CO = "(SELECT id FROM vi_company_base WHERE code='01810.HK')"

BUSINESSES = [
    ('S1', '智能手机', '手机硬件销售；互联网服务收入和利润归 S3，自研芯片等创新业务归 S5。',
     '手机、AIoT、互联网共用生态营业费用，沿用 J-OPEX 按各自收入分摊；不能因分部独立而漏掉共同获客成本。',
     '经营设备、品牌与渠道对盈利的贡献包含在业务价值中；经营所需现金由 C5 集团统一扣除，集团现金及投资不放进分部价值。'),
    ('S2', 'AIoT 与生活消费产品', 'IoT 与生活消费产品，含其他相关业务；生态链公司的股权投资归资产项目 C8，不重复作为自营业务。',
     '沿用 J-OPEX，按收入分摊生态共同费用；其他相关业务的收入与损益并入本分部。',
     '服务经营的设备、渠道与品牌包含在业务价值中；对外股权持仓在 C8 单独计价，经营所需现金在 C5 统一处理。'),
    ('S3', '互联网服务', '设备用户的广告、游戏及其他互联网服务变现；硬件收入归 S1、S2。',
     '按收入分摊生态共同费用，包含硬件获客所需共同费用的分摊；单独估值不意味着脱离硬件生态。',
     '用户、账户、软件及相关经营资产的贡献包含在盈利估值中，不另加用户或生态溢价；集团现金与投资另算。'),
    ('S4', '智能电动汽车', '汽车及相关服务，不含 AI、大模型、芯片与机器人；延续 J-EV-SPLIT 的估算拆分。',
     '汽车毛利减汽车本身研发、渠道等费用；AI 成本按既有拆分剔出，拆分不确定性仍由 J-EV-SPLIT 跟踪。',
     '汽车工厂及生产设施的经营贡献包含在稳态盈利与期间现金流中，不再按账面固定资产加计；资本开支沿用原假设。'),
    ('S5', 'AI、芯片与机器人', '沿用现有估值分组，暂合并大模型、芯片与机器人；三者商业化路径不同，披露足够后可继续拆分。',
     '与汽车成本分开，集团共用研发的归属仍需核验；沿用 J-AI 整体估值，不新增一笔投入扣减。',
     '直接估值沿用既有整体口径；未来投入及集团现金支持的重叠问题保留在 M8/J-AI，不因本次结构调整视作已解决。'),
]

# 每行：画布要点、机制、关键数字、变化与风险。证据按业务主题选择，并引用该分部既有估值事实。
CANVASES = {'S4': [('汽车消费用户', '面向汽车消费者，用户可能来自小米设备生态之外；沿用集团画布与现有汽车事实。', None, '不能以手机月活直接推算汽车销量。'),
        ('汽车产品与智能体验', '以汽车产品、交付质量及使用体验竞争，与手机硬件和互联网服务分别估值。', None, '产品竞争、价格战与质量反馈。'),
        ('汽车销售、交付及服务渠道', '汽车有专门门店与交付服务体系，同时使用集团品牌和部分渠道能力。', None, '扩张速度与渠道效率。'),
        ('购车到交付后的持续服务', '客户关系跨越订单、交付和车辆使用周期；手机用户关系不能直接替代汽车关系。', None, '订单转交付、服务与口碑。'),
        ('收入＝交付量×平均售价＋相关收入', '沿用汽车稳态经营假设，收入和利润中剔出 AI 等创新业务。', '业务估值 S4；稳态年份 2030', '交付规模、ASP 和稳态利润率。'),
        ('汽车产品、工厂与组织能力', '工厂与生产设施为业务创造利润，其价值包含在稳态盈利与期间现金流中。', '资产边界登记 A4：已含业务估值', '生产、供应链与质量管理仍需验证。'),
        ('产品研发、制造与交付服务', '沿用现有汽车自建工厂及量产描述，资本开支和营运资本沿用原模型。', None, '爬坡中的产能利用率与资金需求。'),
        ('电池与汽车供应链伙伴', '沿用现有电池及供应链证据，供应集中与交付能力影响经营。', None, '供应依赖与零部件成本。'),
        ('汽车毛利减汽车本身费用',
         '汽车经营费用与 AI 投入按 J-EV-SPLIT 拆开；稳态价值加期间现金流，不再加汽车工厂账面价值。',
         '估值参数 S4；拆分依据 J-EV-SPLIT',
         'AI 拆分估计、价格战和执行风险。')]}
ELEMENTS = ['客户细分','价值主张','渠道通路','客户关系','收入来源','核心资源','关键业务','重要合作','成本结构']
EVIDENCE = {'E1': {'B1': ['2026 年二季度手机出货', '2026 年二季度中国大陆：', 'AIoT 连接设备', '全球月活 2026', '2025 年广告收入'],
        'B2': ['2026 年二季度手机出货', 'AIoT 连接设备', '互联网服务：'],
        'B3': ['小米之家：', '全球月活（12 月）'],
        'B4': ['全球月活（12 月）', 'AIoT 连接设备'],
        'B5': ['2025 年 IoT 收入', '2026 年二季度 IoT', '互联网服务：', '2025 年广告收入'],
        'B6': ['AIoT 连接设备', '全球月活 2026', '管理层：未来三年 AI', 'MiMo-V2.5'],
        'B7': ['2025 年研发', '互联网服务：', '管理层：未来三年 AI'],
        'B8': ['存储成本：'],
        'B9': ['生态营业费用率', '2026 年上半年分业务：']},
 'S4': {'B1': ['新一代 SU7'],
        'B2': ['2025 年交付'],
        'B3': ['小米之家：'],
        'B4': ['新一代 SU7'],
        'B5': ['2025 年交付', '2026 年二季度汽车及 AI'],
        'B6': ['2026 年上半年资本开支'],
        'B7': ['2026 年上半年资本开支'],
        'B9': ['汽车及 AI 分部经营开支：']}}

def lit(value):
    return 'NULL' if value is None else "'" + str(value).replace("'", "''") + "'"

def sql():
    out = []
    for sort, (code, name, boundary, cost, assets) in enumerate(BUSINESSES, 1):
        out.append(f"INSERT INTO vi_business_base(company_id,code,name,boundary,asset_boundary,sort) VALUES ({CO},{lit(code)},{lit(name)},{lit(boundary)},{lit(assets)},{sort}) ON CONFLICT (company_id,code) DO NOTHING;")
        business = f"(SELECT id FROM vi_business_base WHERE company_id={CO} AND code={lit(code)})"
        for n, (title, content, metric, trend) in enumerate(CANVASES.get(code, []), 1):
            if metric and metric.strip() not in content:
                content += '\n\n关键数字：' + metric.strip()
            out.append(f"INSERT INTO vi_biz_model_base(company_id,business_id,code,element,title,content,trend) VALUES ({CO},{business},'B{n}',{lit(ELEMENTS[n-1])},{lit(title)},{lit(content)},{lit(trend)}) ON CONFLICT ON CONSTRAINT vi_biz_model_uniq DO NOTHING;")
    pairs = [(code,element,prefix) for code,items in EVIDENCE.items() for element,prefixes in items.items() for prefix in prefixes]
    values = ','.join('('+','.join(map(lit,pair))+')' for pair in pairs)
    out.append(f"""INSERT INTO vi_lnk_biz_model_facts(biz_model_id,fact_id,"createdAt","updatedAt")
SELECT DISTINCT canvas.id,f.id,now(),now() FROM (VALUES {values}) e(business_code,canvas_code,fact_prefix)
LEFT JOIN vi_business_base b ON b.company_id={CO} AND b.code=e.business_code
JOIN vi_biz_model_base canvas ON canvas.company_id={CO} AND canvas.code=e.canvas_code
  AND (canvas.business_id=b.id OR (b.id IS NULL AND e.business_code='E1' AND canvas.business_id IS NULL))
JOIN vi_fact_base f ON f.company_id=canvas.company_id AND f.title LIKE e.fact_prefix||'%'
ON CONFLICT DO NOTHING;""")
    out.append(f"""INSERT INTO vi_change_log_base(company_id,change_date,title,target,old_value,new_value,reason,basis,verification)
SELECT {CO},'2026-10-26','打通多业务商业模式与业务／资产估值','业务分部、商业模式、经营分部估值、资产估值与调整',
'集团九项画布与分部估值没有业务关联；固定资产只能通过其他调整表达。',
'五块业务身份连接分业务画布和三情景估值；现金、投资与负债独立汇总；经营固定资产登记为已含业务估值，不重复加计。',
'按用户要求区分业务估值和资产估值，并明确共享费用、经营资产与未来投入的边界。',
'沿用已有事实与估值输入；不新增资产公允价值，也不裁决 M8／J-AI 的资金口径争议。',
'隔离迁移与空库重建通过；原三情景估值不变；独立固定资产、情景覆盖、缺失金额与重复计价边界已验证。'
WHERE NOT EXISTS(SELECT 1 FROM vi_change_log_base WHERE company_id={CO} AND title='打通多业务商业模式与业务／资产估值');""")
    return '\n\n'.join(out)

if __name__ == '__main__':
    target = Path(__file__).with_name('business_bridge.sql')
    target.write_text('BEGIN;\n'+sql()+'\nCOMMIT;\n')
    print(target)
