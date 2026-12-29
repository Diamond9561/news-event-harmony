# 新闻事件通（HarmonyOS）

「新闻事件通」是鸿蒙开发课程项目的移动端应用，复用 Web 版新闻事件管理系统的 Spring Boot 后端，采用 ArkTS 声明式 UI 与 Stage 模型开发。应用覆盖登录、首页轮播与新闻列表、九分类与新闻资讯、事件追踪、数据洞察、五角色个人中心、新闻详情、事件详情、收藏与观看历史等完整流程。

当前版本：**1.4.0**。本版进一步修正轮播箭头：34vp 圆形按钮整体位于图片内侧、采用约 30% 透明的背景和更淡描边，箭头符号通过全尺寸居中 Stack 与 1vp 光学基线校正位于圆心；第四个页签保持为数据洞察页。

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
- **我的**：由 `@StorageProp('my-user')` 读取五角色用户；`GridRow` 导航、字号选择器、通知 `Toggle`、观看历史管理、关于页和退出登录。历史管理页支持逐条勾选、全选、确认清除，并同步删除 `relationalStore` 中的记录。退出会清空 `AppStorage`、清理路由并替换到登录页。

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

# 从真实后端重新生成 testdata（可选）
node scripts\generate_mock.js
```

`scripts/build.ps1` 会在被忽略的 `.build-sdk` 目录建立最小 SDK 工具链覆盖层，避免 DevEco 26.0.0.461 在部分 Windows 环境中因 `restool` 找不到图像转码 DLL 而构建失败；不需要修改 DevEco 安装目录。也可以在 DevEco Studio 中直接构建。

最新结果见 [1.4 修复报告](docs/RELEASE_1.4_REPORT.md)、[1.3 修复报告](docs/RELEASE_1.3_REPORT.md)、[1.2 修复报告](docs/RELEASE_1.2_REPORT.md)、[1.1 修复报告](docs/RELEASE_1.1_REPORT.md)、[测试报告](docs/TEST_REPORT.md)、[实验对应表](docs/EXPERIMENT_MAPPING.md) 与 [运行截图说明](screenshots/README.md)。

## 数据与状态约定

- 登录用户统一存入 `AppStorage` 的 `my-user`，令牌为 `auth-token`，主框架页签为 `main-tab-index`。
- `relationalStore` 数据库名为 `news_event_local.db`，收藏表与历史表保存在本机。
- 后端返回的相对图片路径统一由 `CoverImage` 拼接图片域名；加载失败时显示应用内置的渐变占位图。
- 模拟数据来自真实接口响应而非人工模板：新闻保留标题、摘要、正文、两张图片、分类、事件和统计字段；事件保留背景、进展、状态、时间和图片字段。

每个版本完成构建、测试与报告后提交并推送至 `main` 分支。
