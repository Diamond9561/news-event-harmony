# 测试与验收记录（1.9）

测试日期：2026-12-29。测试环境：Windows 11、DevEco Studio 26.0.0.461、HarmonyOS SDK API 26.0.0、Node.js 24。

## 1. 构建验证

- 命令：`powershell -ExecutionPolicy Bypass -File scripts\build.ps1`
- 结果：`BUILD SUCCESSFUL`。
- 版本：`1.9.0`（versionCode `1009000`）。
- 产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`，并复制到 `releases/NewsEventTong-debug-unsigned.hap`。
- 资源编译、ArkTS 编译、打包与 PackingCheck 全部通过。未配置签名，因此产物为 unsigned；DevEco Studio 运行时可用自动签名。
- 编译器仅保留课程指定 API（`router.pushUrl/getParams/back`、全局弹窗等）在 API 26 的弃用提示，没有 ArkTS 编译错误。

## 2. 本地单元测试

命令：`powershell -ExecutionPolicy Bypass -File scripts\build.ps1 -Task test`

结果：**Tests run: 38, Failure: 0, Error: 0, Pass: 38, Ignore: 0**。1.9 原始结果保存在 `reports/unit-test-result-1.9.txt`。

| # | 用例 | 覆盖验收点 | 结果 |
| --- | --- | --- | --- |
| 1 | 空账号校验 | 空账号提示 | PASS |
| 2 | 空密码校验 | 空密码提示 | PASS |
| 3 | 账号密码同时为空提示 | 空值分支 | PASS |
| 4 | 错误密码不可匹配演示账号 | 密码错误 | PASS |
| 5 | 普通用户正确登录 | 正确登录、角色字段 | PASS |
| 6 | 五种演示角色均可登录 | 五角色 | PASS |
| 7 | 模拟新闻不少于20条且标题唯一 | 数据规模、非模板化 | PASS |
| 8 | 新闻模型字段完整且封面可区分 | 模型字段、双图数据 | PASS |
| 9 | 搜索按标题来源与摘要真实过滤 | 搜索过滤 | PASS |
| 10 | 分类过滤只保留目标分类 | 分类数据链路 | PASS |
| 11 | 分类页签覆盖九分类加新闻资讯 | 10 个横向页签 | PASS |
| 12 | 事件数量与状态筛选正确 | 事件筛选、8+ 事件 | PASS |
| 13 | 事件状态标签与颜色互不混淆 | 四状态颜色 | PASS |
| 14 | 离线AI回答包含本地标记和可点击来源 | AI 断网兜底 | PASS |
| 15 | 热度排行按综合热度降序 | 轮播/排行热度入口 | PASS |
| 16 | 观看历史勾选支持逐项切换 | 历史管理逐条选择 | PASS |
| 17 | 观看历史只删除已勾选记录 | 历史管理按选中集合删除 | PASS |
| 18 | AI流式响应解析出回答与引用来源 | SSE meta/delta 解析、引用与回答 | PASS |
| 19 | AI流式完成事件可提前结束等待 | event:done 提前结束 | PASS |
| 20 | 数据页分类占比与新闻总数一致 | 新闻资讯汇总 + 9 分类守恒 | PASS |
| 21 | 数据页事件状态统计覆盖四态且总数一致 | 四状态统计 | PASS |
| 22 | 数据页Top10降序且中国国际数量守恒 | Top10 与地区占比 | PASS |
| 23 | 全量图片修订后新闻封面正文与事件图均不重复 | 82 新闻 + 25 事件图片唯一性 | PASS |
| 24 | 普通用户个人中心包含历史关注收藏与推荐 | 普通用户四板块 | PASS |
| 25 | 编辑稿件导入与采编统计口径一致 | 编辑三板块统计 | PASS |
| 26 | 审核待办记录与统计覆盖全部稿件 | 审核三板块统计 | PASS |
| 27 | 研判关注以红心置顶且统计真实事件数 | 研判置顶与统计 | PASS |
| 28 | 管理员只有概览与操作记录且无收藏推荐 | 管理员专属板块 | PASS |
| 29 | 审核驳回理由保存后待办减少并进入记录 | 驳回工作流 | PASS |
| 30 | 审核通过后待办减少并生成通过记录 | 通过工作流 | PASS |
| 31 | 全部角色统计卡片均能下钻到对应记录 | 指标点击下钻 | PASS |
| 32 | 研判具备分类占比、事件状态、热度趋势与研判表 | 专业化研判统计 | PASS |
| 33 | 审核记录混排通过驳回待办且意见逐条不同 | 审核混排与独立意见 | PASS |
| 34 | 稿件与导入列表具备顶部小表和分类状态标签数据 | 编辑/导入筛选数据 | PASS |
| 35 | 管理员操作记录使用审计日志并具备五类型小表 | 管理员审计日志 | PASS |
| 36 | 审核记录支持状态标签与标题搜索 | 审核标签与搜索组合过滤 | PASS |
| 37 | 角色页下钻使用可回退的 section 历史栈 | 页内返回与筛选保留基础 | PASS |
| 38 | 管理员账户管理状态变化并生成动态操作记录 | 账户管理持久化与审计 | PASS |

## 2.1 版本 1.1 回归检查

命令：`node scripts\verify_1_1.js`

```text
PASS 1.1 login hero uses opaque dark background; all light copy contrast >= 4.5:1
PASS 1.1 carousel has looped previous/next controls outside slide click target
PASS 1.1 all secondary pages use one non-overlapping PageHeader with router.back
PASS 1.1 history management supports per-item select, select-all, confirm, disabled empty action and DB sync
```

详细根因、修改与逐项复验见 `docs/RELEASE_1.1_REPORT.md`，原始输出见 `reports/verification-1.1.txt`。

## 2.2 版本 1.2 回归检查

命令：`node scripts\verify_1_2.js`

```text
PASS 1.2 arrows are anchored left/right and vertically centered; title has side gutters and arrows stay outside slide click area
PASS 1.2 AI uses streaming SSE, done-aware completion, 15s hard timeout, request destroy and immediate marked mock fallback
```

命令：`node scripts\diagnose_ai_1_2.js`

```text
loginMs=123
headersMs=4920
firstChunkMs=4920
totalMs=4948
chunks=2
done=true
answerChars=258
citations=5
sampleCitationId=49
PASS backend SSE completed within 15s; slowness is not on backend or in SSE content
```

详细根因、修改与复验见 `docs/RELEASE_1.2_REPORT.md`，原始输出见 `reports/verification-1.2.txt` 与 `reports/ai-diagnosis-1.2.txt`。

## 2.3 版本 1.3 回归检查

命令：`node scripts\verify_1_3.js`

```text
PASS 1.3 arrows use translucent background, 12px side inset and top=81 in a 196px carousel (vertical center)
PASS 1.3 AI tab is removed; data page has four API-backed charts, animated bars, offline fallback and clickable Top10
liveNews=82
liveCategories=新闻资讯:82,时政:4,外交:4,国际:16,经济:14,科技:10,社会:11,文化:8,体育:8,生态:7
liveEvents=25,statuses=tracking:15,phase_completed:5,ended:4,paused:1
liveRegion=中国:66,国际:16
PASS 1.3 live backend numbers satisfy category, status, region and Top10 invariants
```

详细修改与复验见 `docs/RELEASE_1.3_REPORT.md`，原始输出见 `reports/verification-1.3.txt`。

## 2.4 版本 1.4 专项检查

命令：`node scripts\verify_1_4.js`

```text
PASS 1.4 left circle bounds=[32,66] inside image starting at 16
PASS 1.4 circle centerY=98, card centerY=98
PASS 1.4 circle alpha=0.302 (30.2%), more transparent than 1.3
PASS 1.4 arrow glyphs use full-size centered stacks with baseline optical correction and keep click actions
```

详细修改与复验见 `docs/RELEASE_1.4_REPORT.md`，原始输出见 `reports/verification-1.4.txt`。

## 2.5 版本 1.5 专项检查

命令：`node scripts\verify_1_5.js`

```text
PASS 1.5 final news covers=82 unique, content images=82 unique, event covers=25 unique
PASS 1.5 targeted fixes id42/43/50/129/131; opera/coral/moon resolve to their own real photos
PASS 1.5 audit mapping is applied to remote/local news and detail first image uses the same cover field
PASS 1.5 Mine renders computed role sections and RoleCenterPage opens real news/event records
EDITOR manuscripts=82,imports=12,published=82,highPriority=82
REVIEWER pending=2,reviewed=80,covered=82
ANALYST follows=72,pinned=36,highEvents=11,tracking=15
ADMIN news=82,events=25,published=82,operations=10,roles=5
USER followedCategories=4/5/9, followNews=31, recommendations=8
PASS 1.5 five role metric/list counts are computed from the same real data
```

详细修改见 `docs/RELEASE_1.5_REPORT.md`，逐条图片清单见 `docs/IMAGE_AUDIT_1.5.md`，角色报告见 `docs/ROLE_CENTER_1.5_REPORT.md`。

## 2.6 版本 1.6 逐条校验

命令：`node scripts\verify_1_6.js`

```text
PASS 1.6 header, clickable metrics, review workflow, charts, editor states, accounts and operation audit structures present
EDITOR states draft=9,pending=19,rejected=7,published=47
IMPORT success=60,failed=7,duplicate=15
REVIEW initial approved=80,pending=2; after one rejection approved=80,rejected=1,pending=1,covered=82
ANALYST follows=72,pinned=36,highEvents=11,tracking=15
ADMIN news=82,events=25,accounts=5,operations=10 (each type=2)
PASS 1.6 all multi-state distributions and dashboard totals are computed from real records
```

逐条验收见 `docs/RELEASE_1.6_REPORT.md`，角色详情见 `docs/ROLE_CENTER_1.6_REPORT.md`。

## 2.7 版本 1.7 逐条校验

命令：`node scripts\verify_1_7.js`

```text
PASS 1.7 five light symmetric role headers, mixed reviews, editor/import filters and admin audit timeline structures present
EDITOR top table pending=19,published=47,draft=9,rejected=7
IMPORT top table success=60,duplicate=15,failed=7
REVIEW mixed approved=73,rejected=7,pending=2,total=82
ADMIN operation types 发布=2,修改=2,审核=2,删除=2,登录=2,total=10
PASS 1.7 role list counters and tag filter source counts are consistent
```

逐条报告见 `docs/RELEASE_1.7_REPORT.md`，角色细节见 `docs/ROLE_CENTER_1.7_REPORT.md`。

## 2.8 版本 1.8 逐条校验

命令：`node scripts\verify_1_8.js`

```text
PASS 1.8 deepened five role headers, reviewer red tags/search, red selected chips and preserved filter state
PASS 1.8 internal section history handles header back and system back to originating stats/list page
REVIEW tags source 全部=82,已通过=73,已驳回=7,待办=2
PASS 1.8 review tag counts match the mixed record dataset
```

逐条报告见 `docs/RELEASE_1.8_REPORT.md`，角色细节见 `docs/ROLE_CENTER_1.8_REPORT.md`。

## 2.9 版本 1.9 专项检查

命令：`node scripts\verify_1_9.js`

```text
PASS 1.9 fixed chip highlight bug by evaluating selected state directly in build(); all four filter groups turn red
PASS 1.9 reviewer small table and persisted account enable/reset/role management with audit logging present
REVIEW small table 全部=82,已通过=73,已驳回=7,待办=2
ACCOUNT defaults=5; action mock -> accounts enabled/role/password updated, operations 10->11, modify type 2->3
PASS 1.9 summary numbers match real records and account action changes are represented in audit count
```

逐条报告见 `docs/RELEASE_1.9_REPORT.md`，角色细节见 `docs/ROLE_CENTER_1.9_REPORT.md`。

## 3. 真实后端集成验证

命令：`node scripts\verify_api.js`

```text
PASS 五角色登录 admin/editor/reviewer/analyst/user
PASS 分类接口 10 项（新闻资讯 + 9 分类）
PASS 新闻接口 total=82, records=82, 封面与详情图字段完整
PASS 事件接口 25 项，四种状态均存在
PASS AI SSE session=10, message=27, citations=5, answerChars=304
```

原始输出保存在 `reports/api-verification.txt`。上述验证确认应用依赖的五个后端链路契约与字段映射成立，AI 引用包含真实新闻 id、标题、摘要、封面、来源与时间。

## 4. 页面流程验收状态

编译和逻辑层验收已完成；设备端手工用例矩阵如下。当前宿主机的 Pura 90 Pro 模拟器在可用内存不足时会停在开机动画或退出，HDC 未注册成功，因此本报告不把未实际点击的用例标为通过，也不伪造运行截图。

| 验收流程 | 自动化/代码验证 | 设备端手工验证 |
| --- | --- | --- |
| 空账号、密码错误、正确登录 | 单元测试 #1-#6；真实登录接口 PASS | 待可运行设备完成点击验收 |
| 五页签切换 | 代码静态检查、编译通过 | 待可运行设备完成点击验收 |
| 轮播与详情首图一致 | 数据字段完整性 PASS；同一 `coverImage` 传入列表、轮播、详情 | 待可运行设备完成点击验收 |
| 搜索过滤 | 单元测试 #9 PASS | 待可运行设备完成点击验收 |
| 下拉刷新 | `Refresh` 事件编译通过，在线/降级代码路径完整 | 待可运行设备完成手势验收 |
| 事件筛选、详情时间线 | 单元测试 #12-#13 PASS；真实事件接口 PASS | 待可运行设备完成点击验收 |
| 数据页四类图表 | 单元测试 #20-#22 PASS；真实接口分类/状态/地区数字核对 PASS；条形图 `animateTo` 与 Top10 路由编译通过 | 待可运行设备完成页面点击验收 |
| 退出不可返回 | 退出代码执行 `AppStorage.clear`、`router.clear`、`replaceUrl`；登录页 `onBackPress` 拦截 | 待可运行设备完成系统返回键验收 |
| 断网兜底 | 本地副本与降级分支编译通过；离线 AI 单元测试 PASS | 待可运行设备开启飞行模式验收 |

## 5. 运行截图

模拟器实际启动到了锁屏（见 `screenshots/00-environment-emulator-lock.png`），但当前宿主可用内存只有约 0.6–2 GB，3 GB 临时配置下仍会退出，HDC 未注册成功，无法安装 HAP 和操作九个应用页面。`screenshots/` 中其余应用截图保持未生成状态，详细复现方法见 `screenshots/README.md`。在 DevEco Studio 中释放内存、启动 Pura 90 Pro 或连接真机后，可按该清单补齐九张截图。
