# 价值投资研究工作台 · NocoBase 3

应用基于 NocoBase 3 Core 官方 Default 模板 `2.0.0-beta.0`。模板和 Core 包各自使用独立的包版本。安装使用本目录的锁文件。

五家公司的研究链、114 个页面、标签顺序、财报矩阵、Greenwald 三层估值、自定义图表与采集都在本应用源码中。数据库仍执行原有 `vi_*` 视图、约束、触发器和计算函数。旧版页面生成器保留用于回查和回滚。新版应用没有运行时 V2 API 依赖。

## 本机首次迁移

在 `nocobase/` 运行以下命令。需要 Docker Desktop、Node.js 24+、pnpm 11。先完成旧版正在进行的写入和采集，再复制数据。

```sh
VI_DB_NAME=nocobase ./backup.sh
docker compose up -d postgres
./workbench/scripts/init-local.sh
VI_DB_NAME=nocobase python3 workbench/scripts/compare-research-db.py
```

迁移脚本将同一快照中的所有 `public.vi_*` 对象导入独立的 `vi_workbench` 数据库。它不重跑公司种子，研究记录的 ID、关联表、历史财报、手填假设、行情和采集记录随库迁移。原 2.x 数据库和应用存储可以独立恢复。配置与密码留在被 Git 忽略的文件中。

先在另一端口验收。如从别的主机名访问，`WORKBENCH_PUBLIC_ORIGIN` 必须是浏览器实际使用的 origin。

```sh
WORKBENCH_PORT=13001 WORKBENCH_PUBLIC_ORIGIN=http://localhost:13001 \
  docker compose up -d --build workbench
```

访问 [3.x 验收入口](http://localhost:13001/main/)。账号为 `admin@nocobase.com`，初始密码保存在 `storage/v3-migration/admin-login`。当前本机为单管理员工作台，研究接口沿用管理员访问模型。3.x 使用独立的认证数据库和会话。旧数据库里的账号、权限配置和唯一的上传附件（旧版应用 Logo）保存在旧库及旧存储中，业务来源仍使用原记录的 URL。

验收通过后切换原端口。仅停止旧应用容器，PostgreSQL 继续服务。

```sh
docker compose --profile legacy stop app
docker compose up -d --no-deps workbench
```

常用地址为 [新版工作台](http://localhost:13000/main/)。回看旧应用时可启动旧应用并停掉相同端口上的 3.x 服务。两个库从复制时开始独立，切回旧版前需保留 3.x 期间产生的新增研究记录。

```sh
docker compose stop workbench
docker compose --profile legacy up -d app
```

## 从仓库种子开始

没有旧版工作台时，先在 `nocobase/.env` 设置本机 PostgreSQL 的 `DB_PASSWORD`，再运行 `docker compose up -d postgres`，然后运行 `./workbench/scripts/init-local.sh --seed`。这会使用仓库的建表、计算脚本和五家公司的种子，只适用于尚未创建研究库的环境。初始化后可直接启动 `workbench`。

## 日常操作

- `./psql.sh`、`./backup.sh`、财报与跟踪脚本在本机初始化后默认操作 `vi_workbench`。设置 `VI_DB_NAME=nocobase` 可操作旧库。
- `./backup.sh` 备份研究数据库。3.x 的账号、应用配置和运行数据另存于 `workbench/config.yml` 与 Compose 的 `workbench_state` 卷。完整备份时连同这两个位置和本机数据库连接配置一起保管。旧的云备份脚本面向 V2。
- 「立即采集」等同于原来的手动采集链。它按公司读取 `vi_collect_targets()`，保留原始响应、校验去重、回写健康状态。如果增加新来源，在进程配置里以 `VI_COLLECTOR_HOSTS` 声明允许的域名。
- 定时采集沿用原来的停用状态。需要时，在 `workbench/.env.local` 设置 `VI_SCHEDULED_COLLECTION=1` 并重建容器。3.x 「系统设置 / 自动化 / 定时任务」会出现北京时间 18:30 采集、18:40 入库、19:10 自检三项。异常提醒发给初始管理员。
- 本机开发使用 `pnpm dev`。导出 `workbench/.env.local` 中的连接变量后可连接研究库。V3 的发布和运行独立于旧版 NocoBase 镜像。

## 页面与数据维护

- 页面菜单、标签、表格配置在 `client/pages/research/layout.json`，定制 JSX 和图表配置在同目录的 `blocks/`。图表 SQL 在 `server/research/charts.json`。这些文件是应用源码的一部分。
- `server/research/catalog.json` 定义数据库接口可访问的研究数据及字段。表格关联读写使用原外键和中间表。需要变更业务模型时，先维护 `../framework/spec.py` 和 SQL，再更新目录或页面。
- 已有 3.x 研究库可在本目录执行 `../psql.sh < ../framework/sql/migrations/2026-11-28_source_classification.sql`，添加来源类别和新版可靠性，并补录腾讯音乐。旧分级留在原列，研究推导记录保存在底表。
- 2026-12-05 分析前三页结构升级可用 `../psql.sh < ../framework/sql/migrations/2026-12-05_analysis_boundaries.sql` 应用于已有研究库。升级前备份研究库。迁移事务将旧底稿文本与原始关系保存到 `vi_analysis_legacy_archive`，新建库使用五格种子直接初始化。
- 已升级分析前三页的研究库可执行 `../psql.sh < ../framework/sql/migrations/2026-12-05b_analysis_followup.sql`，恢复 G04 的增长前置条件，并把小米 M7 归入手机 × AIoT。
- `scripts/import-v2-layout.py` 是一次性布局迁移工具。输入为 V2 的 `desktopRoutes`、`flowModels`、`flowModelTreePath` 中 `depth=1` 的记录、`vi_*` 的 `fields`、`collections`，按表分别导出的 JSON 数组。还需要 `information_schema.columns` 中公开 `vi_*` 对象的 `table_name,column_name,column_default,is_nullable` 数组，以及 `vi_company` 的 `id → code` 对象。导出的 V2 元数据只在本机迁移目录留存。重新生成前先提交现有改动，生成后审阅 JSX、SQL 和页面差异。
- V2 的腾讯音乐增长假设、其他公司的资产表按集团归属的划分、引用和估值均复用迁移时数据库的定义。原 V2 的资产表里有四家公司的旧筛选引用了已删除的 `business_id`，这里按现有分类改为经营资产/负债与独立资产两组。
- 验收脚本 `scripts/verify-research.mjs` 使用独立浏览器会话，检查未登录请求、五家公司、图表和表格数据请求，并在腾讯音乐待办页创建、编辑、删除一条临时记录。运行前导出同一环境的管理员凭证。修改 `VI_TEST_URL` 可以验收其它端口。

远程 Volcengine 的旧版预览保留在原部署目录。将 3.x 部署到远程时，使用本目录的 Dockerfile、3.x 配置和迁移后的研究库。
