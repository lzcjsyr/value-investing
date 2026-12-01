"""Organize imported company pages by evidence, judgment, valuation and review."""
import json


BUSINESS_TITLE = '业务划分'
BUSINESS_PATH = '分析与假设 / ' + BUSINESS_TITLE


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
        for item in valuation['items']:
            tabs = pages[item['id']]['tabs']
            for tab in tabs[:]:
                if tab['title'] != '业务（编辑）':
                    continue
                tabs.remove(tab)
                key = company['id'] + '-business'
                analysis['items'].insert(0, dict(id=key, title=BUSINESS_TITLE))
                tab['title'] = BUSINESS_TITLE
                pages[key] = dict(id=key, title=BUSINESS_TITLE,
                                  documentTitle=company['title']+' · '+BUSINESS_TITLE, tabs=[tab])
                old_path = '预测与估值 / '+item['title']+' / 业务（编辑）'
                duplicate_path = '商业模式 / 商业模式拆解 / 业务分部（编辑）'
                replacements[duplicate_path+'、'+old_path] = BUSINESS_PATH
                replacements[old_path] = BUSINESS_PATH
                canvas = next(i for i in analysis['items'] if i['title'] == '商业模式拆解')
                canvas_page = pages[canvas['id']]
                canvas_page['tabs'] = [t for t in canvas_page['tabs'] if t['title'] != '业务分部（编辑）']
        evidence['title'] = '资料与事实'
        analysis['title'] = '分析与假设'
        review['title'] = '复核与维护'
        company['items'] = [groups['驾驶舱'], evidence, analysis, valuation, review]
    replacements.update({'研究维护 / 数据来源':'资料与事实 / 数据来源','预测与估值 / 假设依据':'分析与假设 / 假设依据','经营与财务 /':'资料与事实 /','商业模式 /':'分析与假设 /','研究维护 /':'复核与维护 /'})
    text = json.dumps(pages, ensure_ascii=False)
    # Replace combined references before their individual paths.
    for old in sorted(replacements, key=len, reverse=True):
        new = replacements[old]
        text = text.replace(old, new)
    return dict(menu=menu, pages=json.loads(text))
