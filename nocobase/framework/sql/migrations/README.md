# 在线库迁移

本机已执行的迁移：
- `2026-11-11b_hurdle.sql`：统一设置（门槛，全部公司共用）。
- `2026-11-11c_restructure.sql`：估值按 Greenwald 三层重构——建新表、搬数据、删旧估值表（由 `../../tools/restructure_20261111.py` 生成，一次性）。
- `2026-11-11d_epv_statement.sql`：取消估值情景，将第二层改为逐行的调整后利润表。
- `2026-11-12_av_company.sql`：第一层资产价值改为公司口径，资产负债重估按科目类别归集。

- `2026-11-19_fin_stmt_units.sql`：财务报表增加列报币种和单位，兼容旧报表快照。

- `2026-11-27_fact_layer_dependencies.sql`：现有库重建指标视图，移除对假设依据和风险的反向读取。

结构迁移已并入建库脚本。工作台在导入或初始化研究库后执行 `2026-11-27_fin_stmt_sources.sql`，为腾讯音乐登记一条覆盖所有报告期的财务报表数据来源。

- `2026-12-01_metric_three_categories.sql`：定量指标类别收敛为三类（宏观、经营、财务）。行情/利率/汇率/商品归宏观，水文/其他归经营；`vi_disclosed_category` 的 ELSE 分支改输出「经营」；`vi_metric_base.category` 加 CHECK。两个库（nocobase、vi_workbench）均已执行，幂等可重复。

- `2026-12-01_fact_categories.sql`：定性事实保留宏观、经营、财务、治理与监管四类，同步旧版集合字段选项。
- `2026-12-01_remove_event_category.sql`：移除事项分类列、界面视图写入字段和旧版字段登记。
- `2026-12-01_event_tracking_status.sql`：事项跟踪状态统一为跟踪中、已结束，同步旧版集合字段选项。

- `2026-12-01_remove_core_thesis.sql` 将研究检验和证据迁移至现有壁垒、风险、假设依据，删除旧表、关系与视图，更新质量自检。

- `2026-12-02_business_model_canvases.sql` 重整小米和腾讯音乐的画布及证据引用，并保留估值引用的业务记录。空库在公司及估值种子完成后运行。
- `2026-12-02_business_research_scope.sql` 为业务范围添加竞争市场，为产业链与竞争对手添加所属业务。继画布迁移后运行，以初始化小米和腾讯音乐的研究范围。

- `2026-12-04_tme_cf_item_normalization.sql` 按 2018—2025 年 20-F 及 2026 年中报修正腾讯音乐现金流明细。运行前需完成逐期来源登记和报表备注迁移。以 365 个原报位置核对，原报横线存空值并注明原文。

## 分析与假设迁移

- `2026-12-04_analysis_overviews.sql` 衔接业务范围迁移。为长江电力、太阳纸业、中国建筑补齐竞争市场和业务归属，归一五家公司的产业链位置与五力分类，保留自由文本关键数字后移除旧列，并约束业务画布要素唯一。

- `2026-12-05_analysis_boundaries.sql` 将分析前三页迁为五项商业模式、纵向产业链与横向竞争、集团或业务壁垒。原底稿及关系由 `vi_analysis_legacy_archive` 留档，G04 使用同业务或集团级的真实壁垒。新建库直接使用更新后的公司种子。

- `2026-12-05b_analysis_followup.sql` 恢复 G04 的增长前置条件，并将小米 M7 从 S1 归入 E1。已有研究库接在分析前三页结构迁移之后执行。新建库的计算脚本与种子已包含修正。
- `2026-12-05c_business_simplify_and_company_basis.sql` 简化业务分部字段并收敛公司级依据关系。
- `2026-12-07_biz_model_element_short_names.sql` 将商业模式五要素名统一为四字短名（产品价值、获客交付、盈利公式、成本结构、资本循环）。
- `2026-12-08_industry_competition_refactor.sql`、`2026-12-08b_drop_value_chain_effect.sql`、`2026-12-08c_competitor_name_label.sql` 重构产业与竞争树形链路并移除冗余 `effect` 列。
- `2026-12-08d_entity_and_chain_link.sql`、`2026-12-08e_entity_relation_scope.sql` 将 `vi_competitor_base` 升级为 `vi_entity_base`（关键企业）并关联 `vi_value_chain_base`。
- `2026-12-08f_value_chain_cleanup.sql` 清理 `vi_value_chain_base`：`stage` → `name`（必填）、`participant` 可空、`profit_share` → `key_scale`（核心数据）、归档并移除 `counter`。
- `2026-12-09_self_stage_node.sql` 升级「本环节」为正式产业链节点（每块业务至多一条、`parent_id IS NULL`），收紧 `vi_entity_base.value_chain_id NOT NULL` 与横向关系防呆约束。
- `2026-12-09b_unified_qual_quant_basis.sql`、`2026-12-09c_tencent_music_dual_basis.sql`、`2026-12-09d_vinci_qual_basis.sql` 将第一层 6 张分析表的证据关联统一为 `qual_basis`（定性依据）+ `quant_basis`（定量依据），移除 `vi_entity_base.source_id`/`as_of`，并完善腾讯音乐标杆数据与万喜事实依据。
- `2026-12-09e_moat_risk_symmetric_simplify.sql` 对称精简 `vi_moat_base` 与 `vi_risk_base`（统一 `category` / `analysis` / `counter` / `monitoring`、`verdict` 收为 4 档、移除旧年度自动检查并新增 `vi_lnk_moat_metrics`、给 `vi_risk_base` 补 `business_id`）。
- `2026-12-09f_judgment_risks_symmetry.sql` 将 `vi_lnk_risk_judgments` 重命名为 `vi_lnk_judgment_risks`，与 `vi_lnk_judgment_moats` 完全对称收口至 `vi_judgment_base`。
- `2026-12-09g_cleanup_unused_views_and_dml.sql` 清理无调用方的 `vi_fin_metric` 视图及 12 个退役旧表残留的孤儿 `*_dml()` 触发器函数。
- `2026-12-10_replace_fit_score_with_governance.sql` 退役「价投适配度」（`vi_fit_score_base` 及其视图、`vi_fit_score_dml()`），原地替换为公司级「治理与资本配置」（`vi_governance_base` + `vi_lnk_governance_qual_basis` / `vi_lnk_governance_quant_basis` + 视图与写入触发器）。旧 8 维评分与打分理由归档进 `vi_analysis_legacy_archive`；为五家公司写入固定四项（股权治理、管理激励、资本配置、披露财务）并挂接双轨依据；原「可估值性」维度里未在别处覆盖的估计误差说明增量补进 `vi_company_base.layer_reason`；质量自检 C15 由「价值投资适配度」改为「治理与资本配置」（四项齐备且每项至少一条依据才算通过）。单事务、幂等、可重复执行；表结构与内容同源于 `framework/spec.py`、`framework/analysis_seed.py`。
