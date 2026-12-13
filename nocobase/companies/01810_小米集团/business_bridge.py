"""小米商业模式画布的补充证据和历史变更记录。"""
from pathlib import Path

CO = "(SELECT id FROM vi_company_base WHERE code='01810.HK')"

EVIDENCE = {
    'E1': {
        'B1': ['2026 年二季度手机出货', '2026 年二季度中国大陆：', 'AIoT 连接设备'],
        'B2': ['小米之家：', '全球月活（12 月）', '互联网服务：'],
        'B3': ['2025 年 IoT 收入', '2026 年二季度 IoT', '互联网服务：', '2025 年广告收入'],
        'B4': ['生态营业费用率', '2026 年上半年分业务：', '存储成本：'],
        'B5': ['2025 年研发', '2026 年上半年资本开支'],
    },
    'S4': {
        'B1': ['新一代 SU7'],
        'B2': ['小米之家：', '新一代 SU7'],
        'B3': ['2025 年交付', '2026 年二季度汽车及 AI'],
        'B4': ['汽车及 AI 分部经营开支：', '2026 年分部转亏'],
        'B5': ['2026 年上半年资本开支'],
    },
}

def lit(value):
    return 'NULL' if value is None else "'" + str(value).replace("'", "''") + "'"

def sql():
    out = []
    pairs = [(code,element,prefix) for code,items in EVIDENCE.items() for element,prefixes in items.items() for prefix in prefixes]
    values = ','.join('('+','.join(map(lit,pair))+')' for pair in pairs)
    out.append(f"""INSERT INTO vi_lnk_biz_model_qual_basis(biz_model_id,fact_id,"createdAt","updatedAt")
SELECT DISTINCT canvas.id,f.id,now(),now() FROM (VALUES {values}) e(business_code,canvas_code,fact_prefix)
JOIN vi_business_base b ON b.company_id={CO} AND b.code=e.business_code
JOIN vi_biz_model_base canvas ON canvas.business_id=b.id AND canvas.code=e.canvas_code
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
