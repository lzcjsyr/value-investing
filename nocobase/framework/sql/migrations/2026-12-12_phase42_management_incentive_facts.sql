-- Phase 4.2（A）管理激励补年报原文事实
-- 范围：长江电力（治理条目 2）、中国建筑（治理条目 10）补 2025 年年报第四节公司治理原文事实
-- 依据：长江电力 2025 年年度报告（600900.SH-S001）、中国建筑 2025 年年度报告（601668.SH-S001）
-- 口径：仅写入年报原文可核内容；加总金额标注「自算」；不写入任何研究推导

BEGIN;

-- ============================================================
-- 一、长江电力（company_id 1）
-- ============================================================

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '管理层激励安排', '治理与监管',
'2025 年年报第四节公司治理「九、公司股权激励计划、员工持股计划或其他员工激励措施的情况及其影响」：相关激励事项已在临时公告披露且后续实施无进展或变化、股权激励情况、员工持股计划情况、其他激励措施、董事及高级管理人员报告期内被授予的股权激励情况，均勾选「不适用」。「报告期内对高级管理人员的考评机制，以及激励机制的建立、实施情况」为适用：公司坚持经营业绩目标导向、激励约束相统一、短期与中长期相结合，对高级管理人员实行任期制和契约化管理，以固定任期和契约关系为基础，由董事会根据合同或协议约定开展年度和任期考核，并根据考核结果按照《高级管理人员薪酬管理办法》相关规定兑现薪酬。绩效年薪的一定比例递延 3 年支付，递延期内分管业务未发生重大风险损失的按期兑现；止付追索情况为无。',
'2025', '已核验', 'Phase 4.2 管理激励补录；来源为 2025 年年度报告第四节公司治理，已读原文。',
1, (SELECT s.id FROM vi_source_base s WHERE s.code = '600900.SH-S001'), '600900.SH-F024', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '600900.SH-F024');

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '董事高管持股与薪酬', '治理与监管',
'2025 年年报：现任及报告期内离任董事和高级管理人员年初持股数、年末持股数均为 0。报告期内从公司获得的税前薪酬（万元）：刘海波 143.74、段开林 136.04、黄勋 134.55、马之涛 133.79、薛宁 119.76、陆劲松 116.28、潘静 116.06、冉毅川 113.30、张传红 103.03、何红心 88.84、谢俊 80.64、张星燎 67.03、林峰 42.35、詹平原 28.01、姜德政 26.81、袁英平 25.24，独立董事黄德林、黄峰、李文中、孙正运各 18.00；按上述 20 人加总约 1,547 万元（自算）。',
'2025', '已核验', 'Phase 4.2 管理激励补录；来源为 2025 年年度报告第四节公司治理，已读原文。加总金额为自算，年报未直接给出合计数。',
1, (SELECT s.id FROM vi_source_base s WHERE s.code = '600900.SH-S001'), '600900.SH-F025', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '600900.SH-F025');

-- ============================================================
-- 二、中国建筑（company_id 7）
-- ============================================================

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '股权激励限制性股票回购注销', '治理与监管',
'2025 年年报第四节公司治理「九、公司股权激励计划、员工持股计划或其他员工激励措施的情况及其影响」：相关激励事项为 2025 年 1 月 3 日发布的《股权激励限制性股票回购注销实施公告》——本次回购注销限制性股票涉及激励对象共计 2,652 名，合计拟回购注销限制性股票 289,932,000 股；本次回购注销完成后，公司股权激励限制性股票数量将为 0 股，公司将减少注册资本暨股本 289,932,000 元（股），减少后的注册资本暨股本为 41,320,390,444 元（股）。临时公告未披露或有后续进展的股权激励情况、员工持股计划情况、其他激励措施均为「不适用」。',
'2025-01-03', '已核验', 'Phase 4.2 管理激励补录；来源为 2025 年年度报告第四节公司治理，已读原文。',
7, (SELECT s.id FROM vi_source_base s WHERE s.code = '601668.SH-S001'), '601668.SH-F033', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '601668.SH-F033');

INSERT INTO vi_fact_base (title, category, statement, occurred_at, verify_status, notes, company_id, source_id, code, created_at, updated_at)
SELECT '董事高管薪酬与考核披露', '治理与监管',
'2025 年年报：公司董事（不包括独立董事）和高级管理人员，在公司领取的本年度报酬总额（包括基本工资、绩效奖金、保险福利及津补贴等）为 117.77 万元；独立董事本年度的津贴总额为 35.87 万元；报告期末全体董事和高级管理人员实际获得的薪酬合计 153.64 万元。年薪对「报告期内对高级管理人员的考评机制，以及激励机制的建立、实施情况」仅指引参阅本节「三、董事和高级管理人员的情况」，未披露具体考核指标与完成情况。',
'2025', '已核验', 'Phase 4.2 管理激励补录；来源为 2025 年年度报告第四节公司治理，已读原文。',
7, (SELECT s.id FROM vi_source_base s WHERE s.code = '601668.SH-S001'), '601668.SH-F034', now(), now()
WHERE NOT EXISTS (SELECT 1 FROM vi_fact_base f WHERE f.code = '601668.SH-F034');

-- ============================================================
-- 三、治理条目改写（依据新增事实）
-- ============================================================

UPDATE vi_governance_base
SET title = '无股权激励与员工持股，董事高管零持股，激励以任期制契约化考核与绩效年薪递延为主',
    analysis = '2025 年年报：股权激励计划、员工持股计划、其他激励措施及董事高管报告期内被授予股权激励情况均为「不适用」；对高级管理人员实行任期制和契约化管理，由董事会按合同或协议约定开展年度和任期考核，按《高级管理人员薪酬管理办法》兑现薪酬，绩效年薪的一定比例递延 3 年支付。董事和高级管理人员年初、年末持股数均为 0，在公司领取的税前薪酬按 20 人加总约 1,547 万元（自算）。控股股东以增持表达态度（事实：控股股东增持）。',
    counter = '管理层不持有公司股份、激励以考核与递延薪酬为主，与股东回报（每股股息、股价）直接挂钩的安排仍无可核验证据。',
    updated_at = now()
WHERE id = 2 AND company_id = 1;

UPDATE vi_governance_base
SET title = '股权激励限制性股票已于 2025 年全部回购注销，管理层薪酬与考核未见与每股回报挂钩的安排',
    analysis = '2025 年年报：股权激励限制性股票经 2025 年 1 月 3 日《股权激励限制性股票回购注销实施公告》回购注销 289,932,000 股（激励对象 2,652 名），回购注销完成后股权激励限制性股票数量为 0 股；员工持股计划与其他激励措施为「不适用」。董事（不包括独立董事）和高级管理人员在公司领取的本年度报酬总额 117.77 万元、独立董事津贴 35.87 万元，合计 153.64 万元。控股股东增持与国资委推动市值管理是当前可核验的外部约束，管理层对 2026 年度每股派息保持平稳的表述见分红政策事实。',
    counter = '激励计划已终止，年报未披露管理层考核指标与完成情况，无法判断管理层与中小股东利益是否对齐，这是本项的主要缺口。',
    updated_at = now()
WHERE id = 10 AND company_id = 7;

-- ============================================================
-- 四、挂接治理依据
-- ============================================================

INSERT INTO vi_lnk_governance_qual_basis (governance_id, fact_id)
SELECT 2, f.id FROM vi_fact_base f WHERE f.code = '600900.SH-F024'
AND NOT EXISTS (SELECT 1 FROM vi_lnk_governance_qual_basis l WHERE l.governance_id = 2 AND l.fact_id = f.id);

INSERT INTO vi_lnk_governance_qual_basis (governance_id, fact_id)
SELECT 2, f.id FROM vi_fact_base f WHERE f.code = '600900.SH-F025'
AND NOT EXISTS (SELECT 1 FROM vi_lnk_governance_qual_basis l WHERE l.governance_id = 2 AND l.fact_id = f.id);

INSERT INTO vi_lnk_governance_qual_basis (governance_id, fact_id)
SELECT 10, f.id FROM vi_fact_base f WHERE f.code = '601668.SH-F033'
AND NOT EXISTS (SELECT 1 FROM vi_lnk_governance_qual_basis l WHERE l.governance_id = 10 AND l.fact_id = f.id);

INSERT INTO vi_lnk_governance_qual_basis (governance_id, fact_id)
SELECT 10, f.id FROM vi_fact_base f WHERE f.code = '601668.SH-F034'
AND NOT EXISTS (SELECT 1 FROM vi_lnk_governance_qual_basis l WHERE l.governance_id = 10 AND l.fact_id = f.id);

-- ============================================================
-- 五、变更日志
-- ============================================================

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 新增事实 F024 管理层激励安排', 'vi_fact_base code 600900.SH-F024', '（无）',
'新增事实行', 'Phase 4.2：管理激励条目补年报原文事实', '长江电力 2025 年年度报告第四节公司治理', '已读原文', 1
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 新增事实 F024 管理层激励安排');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 新增事实 F025 董事高管持股与薪酬', 'vi_fact_base code 600900.SH-F025', '（无）',
'新增事实行', 'Phase 4.2：管理激励条目补年报原文事实', '长江电力 2025 年年度报告第四节公司治理', '已读原文；加总金额为自算', 1
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 新增事实 F025 董事高管持股与薪酬');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 新增事实 F033 股权激励限制性股票回购注销', 'vi_fact_base code 601668.SH-F033', '（无）',
'新增事实行', 'Phase 4.2：管理激励条目补年报原文事实', '中国建筑 2025 年年度报告第四节公司治理', '已读原文', 7
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 新增事实 F033 股权激励限制性股票回购注销');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 新增事实 F034 董事高管薪酬与考核披露', 'vi_fact_base code 601668.SH-F034', '（无）',
'新增事实行', 'Phase 4.2：管理激励条目补年报原文事实', '中国建筑 2025 年年度报告第四节公司治理', '已读原文', 7
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 新增事实 F034 董事高管薪酬与考核披露');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '长江电力 管理激励条目改写', 'vi_governance_base id 2',
'未见与股东回报挂钩的激励安排，管理层利益绑定待补录',
'无股权激励与员工持股，董事高管零持股，激励以任期制契约化考核与绩效年薪递延为主',
'Phase 4.2：依据 F024、F025 年报原文改写标题、analysis 与 counter', '长江电力 2025 年年度报告第四节公司治理', '已读原文', 1
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 1 AND l.title = '长江电力 管理激励条目改写');

INSERT INTO vi_change_log_base (change_date, title, target, old_value, new_value, reason, basis, verification, company_id)
SELECT DATE '2026-12-12', '中国建筑 管理激励条目改写', 'vi_governance_base id 10',
'未见与每股回报挂钩的激励安排，约束来自控股股东与市值管理',
'股权激励限制性股票已于 2025 年全部回购注销，管理层薪酬与考核未见与每股回报挂钩的安排',
'Phase 4.2：依据 F033、F034 年报原文改写标题、analysis 与 counter', '中国建筑 2025 年年度报告第四节公司治理', '已读原文', 7
WHERE NOT EXISTS (SELECT 1 FROM vi_change_log_base l WHERE l.company_id = 7 AND l.title = '中国建筑 管理激励条目改写');

COMMIT;
