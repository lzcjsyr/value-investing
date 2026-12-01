BEGIN;

UPDATE vi_source_base s SET
 title='香港交易所｜腾讯音乐港股收盘价（2025—2026 年历史补数，港元、不复权）',
 publisher='香港交易所', source_category='公共机构发布', reliability_grade='一级·高可信',
 url='https://www.hkex.com.hk/eng/stat/smstat/dayquot/qtn.asp',
 summary='原始出处为港交所主板每日行情，证券代码 01698，采用港元、不复权日收盘价。',
 limitations='下载渠道为腾讯行情 K 线：https://web.ifzq.gtimg.cn/appstock/app/fqkline/get?param=hk01698,day 。本条历史补数尚未逐日与港交所原表对照；已核对的 16 条另关联至港交所已核对批次。',
 verify_status='待核验'
FROM vi_company_base c WHERE c.id=s.company_id AND c.code='01698.HK'
 AND s.title LIKE '腾讯音乐港股收盘价：腾讯 K 线收盘价%';

UPDATE vi_metric_base m
SET source_name='原始出处：香港交易所主板每日行情（01698，港元、不复权）；采集渠道：腾讯行情，历史日线由腾讯 K 线接口补齐。'
FROM vi_company_base c WHERE c.id=m.company_id AND c.code='01698.HK' AND m.name='腾讯音乐港股收盘价'
 AND m.source_name IS DISTINCT FROM '原始出处：香港交易所主板每日行情（01698，港元、不复权）；采集渠道：腾讯行情，历史日线由腾讯 K 线接口补齐。';

UPDATE vi_source_base s SET
 title='腾讯音乐｜2026 年第二季度业绩电话会问答（官方回放）',
 publisher='腾讯音乐娱乐集团', source_category='公司发布', material_type='电话会回放',
 source_type='官方业绩交流', reliability_grade='二级·有条件采信', publish_date=DATE '2026-08-11',
 url='https://ir.tencentmusic.com/Events?item=45',
 summary='原始出处为腾讯音乐公司业绩电话会；本条用于核对管理层在问答中的表述。',
 limitations='公司官方回放：https://webcast.tencentmusic.com/faihq2 。问答文字取得渠道为 The Motley Fool 公开转录：https://www.fool.com/earnings/call-transcripts/2026/08/18/tencent-music-tme-q2-2026-earnings-call-transcript/ 。转录有口译和识别误差，具体引述待与官方录音核对。原岗底斯纪要 file-id 6376186 留档。',
 verify_status='仅定位入口'
FROM vi_company_base c WHERE c.id=s.company_id AND c.code='01698.HK'
 AND s.title='The Motley Fool｜腾讯音乐 2026 年第二季度业绩电话会公开逐字稿';

UPDATE vi_source_base s SET
 title='腾讯音乐｜2026 年第二季度业绩电话会官方发言稿',
 material_type='其他资料', url='https://ir.tencentmusic.com/download/TME+Transcript+2Q26.pdf',
 summary='腾讯音乐投资者关系网站发布的电话会书面发言稿。',
 limitations='本稿覆盖开场陈述。分析师问答另见公司官方回放。',
 verify_status='已读原文'
FROM vi_company_base c WHERE c.id=s.company_id AND c.code='01698.HK'
 AND s.title='2026 年第二季度业绩电话会（官方回放）';

UPDATE vi_source_base s SET
 title='腾讯音乐历年公司披露｜三大财务报表（港股及美股口径）',
 publisher='腾讯音乐娱乐集团', source_category='公司发布', material_type='财报', reliability_grade='一级·高可信',
 url='https://ir.tencentmusic.com/Financial-results',
 limitations='原始出处为腾讯音乐公司财报。下载渠道：东方财富，经 AKShare 提取，港股格式为主；2017—2018 年采用美股格式。已有记录表明 2024、2025 年与业绩公告核对一致；逐期数据覆盖及美股格式现金流缺项沿用原口径。美国年报索引：https://www.sec.gov/Archives/edgar/browse/?CIK=1744676 。'
FROM vi_company_base c WHERE c.id=s.company_id AND c.code='01698.HK'
 AND s.title='东方财富港股/美股格式三大报表（akshare 取数）';

UPDATE vi_source_base s SET
 title='腾讯音乐历年公司披露｜历史年度财务模型的原始资料',
 publisher='腾讯音乐娱乐集团', source_category='公司发布', material_type='财报',
 reliability_grade='一级·高可信', url='https://www.sec.gov/Archives/edgar/browse/?CIK=1744676',
 limitations=concat_ws(E'\n','原始出处为腾讯音乐历年 20-F 及业绩公告。东方财富与 AKShare 为数据下载和汇编渠道。以下为本工作台的计算及口径说明。',s.limitations)
FROM vi_company_base c WHERE c.id=s.company_id AND c.code='01698.HK'
 AND s.title='腾讯音乐历史年度数据口径（2017—2025）';

UPDATE vi_source_base s SET
 limitations=concat_ws(E'\n',s.limitations,'公司发布原文由 SEC EDGAR 提供下载；岗底斯为先前检索渠道。')
FROM vi_company_base c WHERE c.id=s.company_id AND c.code='01698.HK'
 AND s.title='2026 年第二季度未经审计财务业绩公告'
 AND coalesce(s.limitations,'') NOT LIKE '%岗底斯为先前检索渠道%';

UPDATE vi_source_base s SET
 title='腾讯音乐股价及港元兑人民币历史行情（港股、汇率分列出处）',
 summary='境内外股价反应的参考资料。港股收盘价原始发布机构为港交所（01698），腾讯行情是历史补数下载渠道。美股原始交易市场为纽交所（TME）。旧港元兑人民币报价取自腾讯行情。',
 limitations='港股官方行情：https://www.hkex.com.hk/eng/stat/smstat/dayquot/qtn.asp 。港元兑人民币另有香港金管局公开统计可供独立对照：https://apidocs.hkma.gov.hk/documentation/market-data-and-statistics/monthly-statistical-bulletin/er-ir/er-eeri-daily/ 。金管局口径为每单位人民币折合港元，取倒数才可比较；其统计口径与旧报价可能不同。'
FROM vi_company_base c WHERE c.id=s.company_id AND c.code='01698.HK'
 AND s.title LIKE '腾讯行情 K 线：腾讯音乐港股日线与港元兑人民币%';

COMMIT;
