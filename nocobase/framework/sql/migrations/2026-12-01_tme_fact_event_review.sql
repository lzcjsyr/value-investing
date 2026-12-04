BEGIN;

WITH assignments(fact_title,event_name) AS (VALUES
  ('三季度并表与收入组合','喜马拉雅收购'),
  ('续费率与付费墙','同业对比')
)
UPDATE vi_fact_base f SET event_id=e.id
FROM assignments a
JOIN vi_company_base c ON c.code='01698.HK'
JOIN vi_event_base e ON e.company_id=c.id AND e.name=a.event_name
WHERE f.company_id=c.id AND f.title=a.fact_title AND f.event_id IS NULL;

WITH reviewed(fact_title,source_title,note) AS (VALUES
  ('管理层应对','2026 年第二季度业绩电话会问答（官方回放）',
   '2026-12-01 复核：8 月 11 日电话会问答，梁柱在高盛提问下谈轻度用户、SVIP 及周边、演出和长音频权益；胡敏在后续问答中确认 7 月起按统一 ROI 标准恢复喜马拉雅投放。公开英文口译转录：https://www.fool.com/earnings/call-transcripts/2026/08/18/tencent-music-tme-q2-2026-earnings-call-transcript/ 。核验对象为管理层当时的表述。'),
  ('2026 年业绩指引','2026 年第二季度业绩电话会问答（官方回放）',
   '2026-12-01 复核：8 月 11 日电话会问答，胡敏预计下半年毛利率同比略降，全年销售及运营费用略增、考虑借款后净利率略降、EBITDA 略增。公开英文口译转录：https://www.fool.com/earnings/call-transcripts/2026/08/18/tencent-music-tme-q2-2026-earnings-call-transcript/ 。此为当时展望。'),
  ('利润汇出的预提税与外汇限制','腾讯音乐 2025 年 Form 20-F',
   '2026-12-01 复核：2025 年 Form 20-F 第 3 页列示人民币 17,247 百万元及 1,725 百万元，第 8—9 页列示法定储备与外汇条件。2024 年的 17,453 百万元及 1,745 百万元见当年 Form 20-F 第 3 页：https://www.sec.gov/Archives/edgar/data/1744676/000095017025056949/tme-20241231.htm 。')
)
UPDATE vi_fact_base f
SET verify_status='已核验',source_id=s.id,
    notes=concat_ws(E'\n',nullif(f.notes,''),r.note)
FROM reviewed r
JOIN vi_company_base c ON c.code='01698.HK'
JOIN vi_source_base s ON s.company_id=c.id AND s.title=r.source_title
WHERE f.company_id=c.id AND f.title=r.fact_title AND f.verify_status='待核验';

COMMIT;
