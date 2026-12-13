import React from "react";

export default async function renderBlock(ctx) {
const { React } = ctx.libs;
const { Card, Typography, Space, Table, Collapse, theme, Divider } = ctx.libs.antd;
const { Title, Paragraph, Text, Link } = Typography;
const sections = [
 { n:'01', title:'资料与事实', sub:'把证据存清楚，让每个判断都能回到出处。', principle:'来源统一在「资料与事实 / 信息来源」登记；数字和事实在这里各存一处，分析时通过关联引用。指标定义和逐期数值分开；报表已有的数字优先由报表计算，减少重复录入。',
 rows:[
 ['信息来源','一份年报、公告或其他来源','vi_source_base → vi_source','登记出处、日期和核验信息，供报表、逐期数值和定性事实引用。'],
 ['财务报表','一条报表科目 × 一个报告期','vi_fin_stmt_base → vi_fin_stmt','后台按科目存，前台转成“科目 × 报告期”矩阵；切换累计与单季查看。'],
 ['定量指标','一个指标定义；每一期数值另存','vi_metric_base ＋ vi_observation_base → vi_metric / vi_series','前台每个指标一行，点「查看」可看趋势和逐期数据。报表计算指标读取财务报表。'],
 ['定性事实','一件事项；其下每个侧面各一行','vi_event_base ＋ vi_fact_base → vi_event / vi_fact','“事项”聚合一件事的进展，“全部事实”编辑各侧面，保留日期、来源与核验状态。']
 ],
 steps:['先在「资料与事实 / 信息来源」登记来源，再补报表、指标或定性事实。','新一期数字进入已有指标；核对期间、单位与口径。','在商业模式与假设依据中关联事实、指标，避免反复抄写。'],
 note:'各公司的定量指标按宏观、经营、财务筛选，同业指标属于经营。各公司可按需引用共享的宏观指标。' },
 { n:'02', title:'复核与维护', sub:'让缺口有去处，让修改有来由。', principle:'自动检查、人工待办和变更记录各司其职。自检回答“哪里有异常”，待办回答“下一步做什么”，日志回答“改了什么、为什么改”。',
 rows:[
 ['质量自检','一项规则的检查结果','vi_check（计算视图）','读取当前数据和模型自动判断；回到对应底稿或假设修正，再刷新查看。'],
 ['待办清单','一件做完即可关闭的事','vi_issue_base → vi_issue','维护级别、影响范围、完成条件、状态与进展，解决后关闭。'],
 ['变更日志','一次有意义的数据或假设修改','vi_change_log_base → vi_change_log','记录对象、旧值、新值、理由、依据与验证，便于日后复盘。']
 ],
 steps:['先看自检；需要人工补资料或核验的工作写入待办。','修正底稿或模型输入，刷新检查并验证结果。','重要修改补一条日志；满足完成条件后关闭待办。'],
 note:'壁垒检验条件放“竞争壁垒”，长期观察的数关联指标，不堆进待办。质量自检同时含三层估值的检查 G01–G09（也显示在“预测与估值 / ⑤ 股权价值”）。' },
 { n:'03', title:'基本面分析', sub:'从赚钱机制走到可检验的判断。', principle:'商业模式解释内部赚钱机制，产业与竞争解释外部利润分配与竞争，竞争壁垒解释超额回报如何防守和证伪，治理与资本配置回答赚到的钱能否落到中小股东手里。下行风险事件写入风险分析，每条原始事实统一关联引用；落实到估值参数的判断在「预测与估值 / 假设依据」维护。',
 rows:[
 ['商业模式','一个业务范围中的一项画布要素','vi_biz_model_base → vi_biz_model','五项依次解释客户价值、获客交付与留存、收入公式、单位经济学和资本现金循环。经营跟踪重点记录观察项和口径。'],
 ['产业与竞争','一个产业链环节；一个关键企业','vi_value_chain_base ＋ vi_entity_base → 对应前台集合','每块业务固定一个「本环节」节点作为交易链中心，记录环节集中度、利润池与竞争烈度；关键企业一律挂在所属环节下，挂「本环节」的横向对象必须填关系，挂上下游、监管与互补环节的不填关系。'],
 ['竞争壁垒','一项壁垒','vi_moat_base → vi_moat','按集团或业务维护差异化机制、伪壁垒和证伪条件。有分项收入预测或增长率大于零，且 RONIC 高于门槛时，G04 检查同业务或集团级强壁垒是否仍能支撑该假设。'],
 ['治理与回报','公司的一项固定要素（每家四项）','vi_governance_base → vi_governance','按公司维护股权治理、管理激励、资本配置、披露财务四项，客观记录制度安排、历史兑现与隐患反证，并挂接定性依据与定量依据；四项齐备且每项至少一条依据时 C15 通过。'],
 ['风险分析','一项风险','vi_risk_base → vi_risk','用矩阵查看可能性与冲击，在明细中维护处理方式和预警信号。']
 ],
 steps:['先从画布了解盈利和资本投入，再看纵向产业链和关键企业。','到“明细（编辑）”补定性依据、定量依据及正反论证，再作裁决。','将影响估值的判断写入「预测与估值 / 假设依据」，经复核后调整估值输入。'],
 note:'事实、壁垒和模型参数分别记录。估值输入通过假设依据追溯。研究范围和估值单元共用 vi_business_base 的业务身份，各自在页面按对应业务查看。' }
];
function Page(){
 const { token } = theme.useToken();
 return <div style={{maxWidth:1080,margin:'0 auto',padding:'24px 12px 36px'}}>
  <Text type="secondary" style={{fontSize:12,letterSpacing:2}}>研究工作台 · 使用与设计</Text>
  <Title level={2} style={{margin:'8px 0 12px'}}>从底稿到判断，再到持续维护</Title>
  <Paragraph type="secondary" style={{maxWidth:780,marginBottom:10}}>一份证据，多处引用；一套底表，按公司呈现。前台把记录组织成表格、图和看板，后台保存可追溯的原始记录与关联。</Paragraph>
  <Paragraph style={{marginBottom:26}}><Text strong>资料与事实 → 基本面分析 → 预测与估值 → 复核与维护</Text></Paragraph>
  <Paragraph type="secondary">在各公司「基本面分析 / 治理与回报」页查看和编辑股权治理、管理激励、资本配置、披露财务四项。现状与机制、反证及双轨依据存入 vi_governance_base，供质量自检 C15 读取。四项齐备且每项至少挂接一条依据时 C15 通过。</Paragraph>
  <Space direction="vertical" size={20} style={{width:'100%'}}>
   {sections.map(s=><Card key={s.n} style={{borderRadius:14}} styles={{body:{padding:24}}}>
    <Space align="baseline" size={12}><Text style={{color:token.colorPrimary,fontSize:13}}>{s.n}</Text><Title level={3} style={{margin:0}}>{s.title}</Title></Space>
    <Paragraph type="secondary" style={{margin:'6px 0 18px'}}>{s.sub}</Paragraph>
    <Paragraph style={{lineHeight:1.85}}>{s.principle}</Paragraph>
    <Table size="small" pagination={false} rowKey={r=>r[0]} dataSource={s.rows} scroll={{x:640}} columns={[
     {title:'前台入口',width:170,render:(_,r)=><Text strong>{r[0]}</Text>},
     {title:'底表里的一行',width:230,render:(_,r)=>r[1]},
     {title:'前台如何呈现',render:(_,r)=>r[3]}
    ]}/>
    <Divider style={{margin:'18px 0'}}/>
    <Text strong>怎么使用</Text>
    <ol style={{paddingLeft:20,margin:'10px 0 14px',lineHeight:1.9}}>{s.steps.map(t=><li key={t}>{t}</li>)}</ol>
    <Paragraph type="secondary" style={{fontSize:13,marginBottom:14}}>{s.note}</Paragraph>
    <Collapse ghost size="small" items={[{key:'tables',label:'查看后台表的对应关系',children:<Space direction="vertical" size={10} style={{width:'100%'}}>{s.rows.map(r=><div key={r[0]}><Text strong>{r[0]}</Text><br/><Text type="secondary" style={{fontSize:12,overflowWrap:'anywhere'}}>{r[2]}</Text></div>)}<Text type="secondary" style={{fontSize:12}}>_base 保存基础记录；前台集合与计算视图组织展示。关联字段连接不同记录，不需要复制内容。</Text></Space>}]} />
   </Card>)}
  </Space>
  <Paragraph type="secondary" style={{fontSize:12,margin:'20px 0 0'}}>按当前五家公司页面与表结构整理 · 2026-12-05 · <Link href={ctx.pagePrefix + "vsha1l0e5il"}>完整数据结构</Link></Paragraph>
 </div>;
}
ctx.render(<Page/>);
}
