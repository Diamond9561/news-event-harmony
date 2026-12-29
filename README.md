# 新闻事件通（HarmonyOS）

「新闻事件通」是鸿蒙开发课程项目的移动端应用，复用 Web 版新闻事件管理系统的 Spring Boot 后端，采用 ArkTS 声明式 UI 与 Stage 模型开发。应用覆盖登录、首页轮播与新闻列表、九分类与新闻资讯、事件追踪、数据洞察、五角色个人中心、新闻详情、事件详情、收藏与观看历史等完整流程。

当前版本：**1.6.0**。本版缩短并重排个人中心顶部；全部角色统计卡支持下钻；审核支持通过、带理由驳回并持久化；编辑稿件/导入记录提供多状态分布；研判、编辑、审核、管理员统计页增加图表；管理员“用户账户”可查看五个账号；操作记录写清操作人、时间、类型和对象。

## 快速开始

1. 用 DevEco Studio 打开项目根目录，等待 ohpm 同步完成。
2. 选择 API 26（HarmonyOS 6.0.0 及以上）的手机模拟器或真机。
3. 运行 `entry` 模块。首次安装如提示签名，使用 DevEco Studio 自动签名即可。
4. 登录页已预填普通用户 `user / 123456`，也可以点选其他演示角色：

| 角色 | 账号 | 密码 | “我的”页专属内容 |
| --- | --- | --- | --- |
| 普通用户 | `user` | `123456` | 收藏推荐 |
| 编辑 | `editor` | `123456` | 我的稿件 |
| 审核 | `reviewer` | `123456` | 我的待办 |
| 管理员 | `admin` | `123456` | 管理概览 |
| 研判分析员 | `analyst` | `123456` | 我的关注 |

后端地址为 `http://124.223.214.39/api`。应用已声明 `ohos.permission.INTERNET`，并通过 `network_config.json` 允许访问明文 HTTP 后端。网络失败或接口异常时自动展示随工程打包的真实接口副本，并在页面展示“本地/离线”状态。

## 工程结构

```text
entry/src/main/ets/
├── components/       CoverImage、NewsCard、EventCard、ImagePreviewDialog、PageHeader
├── constants/        后端地址、图片域、AppStorage key 与主题色
├── entryability/     UIAbility 入口，初始化 relationalStore
├── models/           User、NewsItem、EventItem、AiMessage 等接口与泛型响应
├── pages/            Index、MainPage、新闻/事件详情、排行、列表、历史管理、关于
├── testdata/         27 条新闻、10 个事件、10 个分类的真实响应副本
├── utils/            HTTP、业务服务、数据统计 Analytics、纯逻辑、本地数据库、hilog
└── views/            HomePage、CategoryPage、EventPage、DataPage、MinePage
```

## 主要功能

- **首页**：`Search` 实时过滤、8 条 `Swiper` 自动轮播、约 30% 透明的左右箭头（34vp 圆形完整位于图片内侧、圆心与 196vp 卡片中心重合、支持循环翻页）、新闻列表、已看过标记、下拉 `Refresh`、热度排行入口和 `swipeAction` 侧滑隐藏。
- **分类**：横向页签包含“新闻资讯”与九个分类，切换后立即显示对应新闻。
- **新闻详情**：标题、来源、时间、摘要、正文、要点、相关新闻和固定操作栏；封面与正文图均可点击后通过 `CustomDialog` 放大；点赞带动画，收藏写入本地数据库。
- **事件**：四种状态以不同颜色标记并支持筛选；事件详情由 `router.getParams()` 取得 id 后用 `find` 定位事件，展示背景、最新进展、时间线和可点击的关联新闻。
- **数据**：第四个页签展示新闻资讯汇总与九个分类的横向条形图、四种事件状态数量、热度排行 Top10、中国/国际占比；条形图通过 `animateTo` 生长，数据优先后端接口，失败使用随包真实副本，Top10 可进入新闻详情。
- **我的**：统一使用 170vp 紧凑顶部。普通用户展示历史、关注、收藏、推荐；编辑展示草稿/待审/驳回/发布的稿件及成功/失败/重复导入；审核可真实通过或填写理由驳回；研判提供分类关注、事件状态、热度趋势和重点事件研判表；管理员展示概览、五个用户账户和五类操作审计。模块内所有统计数字卡均可打开对应明细列表。

## 构建与验证

工程提供了可复现的 Windows 脚本：

```powershell
# 生成 ArkTS 调试 HAP
powershell -ExecutionPolicy Bypass -File scripts\build.ps1

# 运行本地单元测试
powershell -ExecutionPolicy Bypass -File scripts\build.ps1 -Task test

# 真实后端接口集成验证
node scripts\verify_api.js

# 1.1 四项修复的结构、对比度与交互约束回归检查
node scripts\verify_1_1.js

# 1.3 轮播样式与数据页统计回归检查（含真实接口数字核对）
node scripts\verify_1_3.js

# 1.4 箭头圆形边界、透明度与符号居中专项检查
node scripts\verify_1_4.js

# 1.5 全量图片唯一性与五角色统计口径校验
node scripts\verify_1_5.js

# 1.6 统计下钻、审核工作流、图表、多状态与操作审计校验
node scripts\verify_1_6.js

# 从真实后端重新生成 testdata（可选）
node scripts\generate_mock.js
```

`scripts/build.ps1` 会在被忽略的 `.build-sdk` 目录建立最小 SDK 工具链覆盖层，避免 DevEco 26.0.0.461 在部分 Windows 环境中因 `restool` 找不到图像转码 DLL 而构建失败；不需要修改 DevEco 安装目录。也可以在 DevEco Studio 中直接构建。

最新结果见 [1.6 修复报告](docs/RELEASE_1.6_REPORT.md)、[1.6 角色中心报告](docs/ROLE_CENTER_1.6_REPORT.md)、[1.5 修复报告](docs/RELEASE_1.5_REPORT.md)、[图片逐条核对清单](docs/IMAGE_AUDIT_1.5.md)、[测试报告](docs/TEST_REPORT.md) 与 [运行截图说明](screenshots/README.md)。

## 数据与状态约定

- 登录用户统一存入 `AppStorage` 的 `my-user`，令牌为 `auth-token`，主框架页签为 `main-tab-index`。
- `relationalStore` 数据库名为 `news_event_local.db`，收藏表与历史表保存在本机。
- 后端返回的相对图片路径统一由 `CoverImage` 拼接图片域名；加载失败时显示应用内置的渐变占位图。
- 离线副本包含全部 82 条新闻和 25 个事件，来自真实接口响应而非人工模板；5 条图片修订同时生成进离线副本，并由服务层统一应用到在线结果。

每个版本完成构建、测试与报告后提交并推送至 `main` 分支。
