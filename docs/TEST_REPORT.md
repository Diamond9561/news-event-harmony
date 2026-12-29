# 测试与验收记录（1.2）

测试日期：2026-12-29。测试环境：Windows 11、DevEco Studio 26.0.0.461、HarmonyOS SDK API 26.0.0、Node.js 24。

## 1. 构建验证

- 命令：`powershell -ExecutionPolicy Bypass -File scripts\build.ps1`
- 结果：`BUILD SUCCESSFUL`。
- 版本：`1.2.0`（versionCode `1002000`）。
- 产物：`entry/build/default/outputs/default/entry-default-unsigned.hap`，并复制到 `releases/NewsEventTong-debug-unsigned.hap`。
- 资源编译、ArkTS 编译、打包与 PackingCheck 全部通过。未配置签名，因此产物为 unsigned；DevEco Studio 运行时可用自动签名。
- 编译器仅保留课程指定 API（`router.pushUrl/getParams/back`、全局弹窗等）在 API 26 的弃用提示，没有 ArkTS 编译错误。

## 2. 本地单元测试

命令：`powershell -ExecutionPolicy Bypass -File scripts\build.ps1 -Task test`

结果：**Tests run: 19, Failure: 0, Error: 0, Pass: 19, Ignore: 0**。1.2 原始结果保存在 `reports/unit-test-result-1.2.txt`。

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
| AI 提问与引用 | 后端 SSE 4.948 秒完成并含 5 条引用；SSE 解析/完成标记单测 PASS；15 秒流式硬超时与立即降级编译通过 | 待可运行设备完成真实点击验收 |
| 退出不可返回 | 退出代码执行 `AppStorage.clear`、`router.clear`、`replaceUrl`；登录页 `onBackPress` 拦截 | 待可运行设备完成系统返回键验收 |
| 断网兜底 | 本地副本与降级分支编译通过；离线 AI 单元测试 PASS | 待可运行设备开启飞行模式验收 |

## 5. 运行截图

模拟器实际启动到了锁屏（见 `screenshots/00-environment-emulator-lock.png`），但当前宿主可用内存只有约 0.6–2 GB，3 GB 临时配置下仍会退出，HDC 未注册成功，无法安装 HAP 和操作九个应用页面。`screenshots/` 中其余应用截图保持未生成状态，详细复现方法见 `screenshots/README.md`。在 DevEco Studio 中释放内存、启动 Pura 90 Pro 或连接真机后，可按该清单补齐九张截图。
