"""Organize imported company pages by evidence, judgment, valuation and review."""
import json
import re


BUSINESS_TITLE = '业务划分'
BUSINESS_PATH = '分析与假设 / ' + BUSINESS_TITLE
INLINE_BUSINESSES = {'小米集团': '01810.HK', '腾讯音乐': '01698.HK'}
COMPANY_CODES = {
    '长江电力': '600900.SH',
    '太阳纸业': '002078.SZ',
    '中国建筑': '601668.SH',
    **INLINE_BUSINESSES,
}


def organize_business_analysis(canvas_page, chain_page, company_code):
    canvas_page['businessAnalysis'] = dict(companyCode=company_code, relatedPageId=chain_page['id'])
    chain_page['businessAnalysis'] = dict(companyCode=company_code, relatedPageId=canvas_page['id'])
    if chain_page['tabs'][0]['title'] == '概览':
        return
    edit_rows = []
    for tab in chain_page['tabs']:
        if tab['title'] not in ('产业链（编辑）', '竞争对手（编辑）'):
            continue
        for row in tab['rows']:
            for col in row:
                for block in col['blocks']:
                    if block['type'] != 'table':
                        continue
                    block['fold'] = tab['title'].removesuffix('（编辑）')
                    for mode in ('edit', 'view'):
                        if mode in block['actions'] and 'business' not in block['actions'][mode]:
                            block['actions'][mode].append('business')
                    if block['collection'] == 'vi_competitor':
                        block['columns'].insert(1, dict(field='business', width=145))
    for tab in ('产业链（编辑）', '竞争对手（编辑）'):
        edit_rows.extend(next(t['rows'] for t in chain_page['tabs'] if t['title'] == tab))
    chain_page['tabs'] = [
        dict(title='概览', rows=[[dict(span=24, blocks=[dict(type='chainOverview')])]]),
        dict(title='明细（编辑）', rows=edit_rows),
    ]
    for tab in canvas_page['tabs']:
        for row in tab['rows']:
            for col in row:
                for block in col['blocks']:
                    if block.get('collection') != 'vi_business':
                        continue
                    block['columns'].append(dict(field='research_market', width=220))
                    for mode in ('add', 'edit', 'view'):
                        if mode in block['actions']:
                            block['actions'][mode].append('research_market')


def business_analysis_fields(catalog):
    business = catalog['vi_business']
    if 'research_market' not in business['fields']:
        business['columns'].append('research_market')
        business['writable'].append('research_market')
        business['fields']['research_market'] = dict(title='竞争市场', kind='input',
            description='填写实际竞争市场，商业模式和产业链与五力会使用这项业务。留空则仅保留业务记录。')
    for name in ('vi_value_chain', 'vi_competitor'):
        coll = catalog[name]
        if 'business_id' not in coll['columns']:
            coll['columns'].append('business_id')
            coll['writable'].append('business_id')
        coll['fields'].setdefault('business_id', dict(title='所属业务（ID）', kind='integer', description=''))
        coll['fields']['business'] = dict(title='所属业务', kind='m2o', description='',
            relation=dict(target='vi_business', foreignKey='business_id', targetKey='id', type='belongsTo', label='name'))


def business_analysis_descriptions(page):
    replacements = {
        '产业链与五力 / 产业链（编辑）': '产业链与五力 / 明细（编辑）/ 产业链',
        '产业链与五力 / 竞争对手（编辑）': '产业链与五力 / 明细（编辑）/ 竞争对手',
    }
    for tab in page['tabs']:
        for row in tab['rows']:
            for col in row:
                for block in col['blocks']:
                    if block['type'] != 'table':
                        continue
                    text = block['description']
                    for old, new in replacements.items():
                        text = text.replace(old, new)
                    if block['collection'] in ('vi_value_chain', 'vi_competitor'):
                        text = text.replace('③ 引用来源：', '③ 引用来源：\n　「所属业务」列 → 分析与假设 / 商业模式 / 明细（编辑）/ 业务范围')
                        text += '\n\n当前业务由页首切换。新增时自动带入所属业务。'
                        if block['collection'] == 'vi_competitor':
                            text += '切到「全公司」可查看公司完整对手库，也可编辑对手的所属业务。'
                    block['description'] = text


def consolidate_fit_score(menu, pages):
    for company in menu:
        groups = {item['title']: item for item in company.get('items', [])}
        if '驾驶舱' not in groups:
            continue
        analysis = groups.get('分析与假设') or groups['商业模式']
        for item in analysis['items'][:]:
            if item['title'] in ('价投适配度', '价值投资适配度'):
                analysis['items'].remove(item)
                pages.pop(item['id'])
        dashboard = pages[groups['驾驶舱']['id']]['tabs'][0]
        rows = []
        for row in dashboard['rows']:
            columns = []
            for col in row:
                blocks = [block for block in col['blocks']
                          if block['type'] != 'fitScore' and not (
                              block['type'] == 'chart' and '适配度' in (block.get('title') or ''))]
                if blocks:
                    columns.append({**col, 'blocks': blocks})
            if columns:
                if len(columns) == 1 and len(row) > 1:
                    columns[0]['span'] = 24
                rows.append(columns)
        rows.append([dict(span=24, blocks=[dict(type='fitScore', companyCode=COMPANY_CODES[company['title']])])])
        dashboard['rows'] = rows

    for page in pages.values():
        if page['title'] not in ('使用说明', '数据结构'):
            continue
        for tab in page['tabs']:
            for row in tab['rows']:
                for col in row:
                    for block in col['blocks']:
                        if block['type'] == 'markdown':
                            block['content'] = fit_score_docs(block['content'])


def fit_score_docs(text):
    text = re.sub(r'^7\. \*\*价投适配度\*\*：.*\n', '', text, flags=re.M)
    text = text.replace('按要求收益率的最高买入价和质量自检。',
                        '隐含年化回报、经营财务趋势和质量自检。页底「价投适配度」可逐项查看并编辑八个维度的评分、理由与证据和反证。')
    text = re.sub(r'，适配度 \d+/40(?=。)', '', text)
    return (text.replace('| 商业模式 | 价投适配度', '| 驾驶舱 | 价投适配度')
            .replace('| 公司 · 驾驶舱 | 驾驶舱 | 只看（图表、汇总） |',
                     '| 公司 · 驾驶舱 | 驾驶舱 | 图表与汇总只读，页底可编辑价投适配度 |')
            .replace('| 公司 · 商业模式 | 价投适配度 | 价投适配度 |\n', ''))


def fit_score_guide(code):
    if "['风险分析 / 价投适配度'" not in code:
        return code
    code = code.replace('最后形成壁垒、风险与适配度判断', '再形成壁垒与风险判断')
    code = re.sub(r"^ *\['风险分析 / 价投适配度'.*$",
                  " ['风险分析','一项风险','vi_risk_base → vi_risk','用矩阵查看可能性与冲击，在明细中维护处理方式和预警信号。']",
                  code, flags=re.M)
    return code.replace('  <Space direction="vertical" size={20}',
                        '  <Paragraph type="secondary">在各公司驾驶舱页底查看和编辑「价投适配度」。评分、理由与证据、反证存入 vi_fit_score_base，供质量自检 C15 读取。评满八项后显示总分和归类。</Paragraph>\n'
                        '  <Space direction="vertical" size={20}', 1)


def organize(menu, pages):
    replacements = {}
    for company in menu:
        groups = {item['title']: item for item in company.get('items', [])}
        if '驾驶舱' not in groups:
            continue
        evidence = groups['经营与财务']
        analysis = groups['商业模式']
        valuation = groups['预测与估值']
        review = groups['研究维护']
        def move(title, source, target, first=False):
            item = next(i for i in source['items'] if i['title'] == title)
            source['items'].remove(item)
            target['items'].insert(0 if first else len(target['items']), item)
        move('数据来源', review, evidence, first=True)
        move('假设依据', valuation, analysis)
        canvas = next(i for i in analysis['items'] if i['title'] in {'商业模式拆解', '商业模式'})
        canvas['title'] = '商业模式'
        canvas_page = pages[canvas['id']]
        canvas_page['title'] = '商业模式'
        canvas_page['documentTitle'] = company['title'] + ' · 商业模式'
        inline_code = INLINE_BUSINESSES.get(company['title'])
        editor_path = '分析与假设 / 商业模式 / 明细（编辑）' if inline_code else BUSINESS_PATH
        if inline_code:
            canvas_tab = next(t for t in canvas_page['tabs'] if t['title'] == '画布')
            canvas_tab['rows'] = [[dict(span=24, blocks=[dict(type='businessCanvas', companyCode=inline_code)])]]
        for item in valuation['items']:
            if inline_code and item['title'] in {'② 盈利能力', '③ 增长价值'}:
                pages[item['id']]['businessEditorId'] = canvas['id']
            tabs = pages[item['id']]['tabs']
            for tab in tabs[:]:
                if tab['title'] != '业务（编辑）':
                    continue
                tabs.remove(tab)
                if inline_code:
                    main_editor = next(t for t in canvas_page['tabs'] if t['title'] == '明细（编辑）')
                    for row in tab['rows']:
                        for column in row:
                            for block in column['blocks']:
                                if block['type'] == 'table' and block['collection'] == 'vi_business':
                                    block['fold'] = '业务范围'
                        main_editor['rows'].append(row)
                else:
                    key = company['id'] + '-business'
                    analysis['items'].insert(0, dict(id=key, title=BUSINESS_TITLE))
                    tab['title'] = BUSINESS_TITLE
                    pages[key] = dict(id=key, title=BUSINESS_TITLE,
                                      documentTitle=company['title']+' · '+BUSINESS_TITLE, tabs=[tab])
                old_path = '预测与估值 / '+item['title']+' / 业务（编辑）'
                duplicate_path = '商业模式 / 商业模式拆解 / 业务分部（编辑）'
                if inline_code:
                    # Shared description replacements are applied to the other companies below.
                    for pilot_item in [canvas, *valuation['items']]:
                        pilot = pages[pilot_item['id']]
                        for pilot_tab in pilot['tabs']:
                            for row in pilot_tab['rows']:
                                for col in row:
                                    for block in col['blocks']:
                                        if 'description' in block:
                                            block['description'] = block['description'].replace(duplicate_path+'、'+old_path, editor_path).replace(old_path, editor_path)
                else:
                    replacements[duplicate_path+'、'+old_path] = BUSINESS_PATH
                    replacements[old_path] = BUSINESS_PATH
                canvas_page['tabs'] = [t for t in canvas_page['tabs'] if t['title'] != '业务分部（编辑）']
        evidence['title'] = '资料与事实'
        analysis['title'] = '分析与假设'
        review['title'] = '复核与维护'
        company['items'] = [groups['驾驶舱'], evidence, analysis, valuation, review]
        if inline_code:
            chain = next(item for item in analysis['items'] if item['title'] == '产业链与五力')
            organize_business_analysis(canvas_page, pages[chain['id']], inline_code)
            for item in [*evidence['items'], *analysis['items']]:
                business_analysis_descriptions(pages[item['id']])
    replacements.update({'研究维护 / 数据来源':'资料与事实 / 数据来源','预测与估值 / 假设依据':'分析与假设 / 假设依据','经营与财务 /':'资料与事实 /','商业模式 /':'分析与假设 /','研究维护 /':'复核与维护 /'})
    text = json.dumps(pages, ensure_ascii=False)
    # Replace combined references before their individual paths.
    for old in sorted(replacements, key=len, reverse=True):
        new = replacements[old]
        text = text.replace(old, new)
    pages = json.loads(text)
    consolidate_fit_score(menu, pages)
    return dict(menu=menu, pages=pages)
