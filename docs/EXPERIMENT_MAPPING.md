# 八份实验知识逐项落位

| 实验 | 必须知识点 | App 中的真实使用位置 |
| --- | --- | --- |
| 实验一：ArkTS 基础 | 类型、接口、泛型、`hilog` | `models/Models.ets` 定义 `User`、`NewsItem`、`EventItem`、`AiMessage` 与 `ApiResponse<T>`、`PageResult<T>`、`DataResult<T>`；`utils/HttpClient.ets` 使用泛型 `get<T>/post<T>/put<T>/delete<T>`；`utils/Logger.ets` 用 `hilog` 输出请求降级与数据库日志。 |
| 实验二：基础组件与弹窗 | `Image`、`Text`、`Button`、`Radio`、`Toggle`、`TextInput` 校验、`Progress`、`AlertDialog`、`CustomDialog` | 登录页的 `Image` 占位、`Text`、`Button`、角色 `Radio`、双向绑定 `TextInput` 与输入校验、`Progress`；新闻详情用 `CustomDialog` 的 `ImagePreviewDialog` 放大图片；我的页用 `Toggle` 和 `AlertDialog` 确认退出。 |
| 实验三：声明式布局 | `Row`、`Column`、`Stack`、`Flex`、`RelativeContainer`、`GridRow/GridCol` | 卡片与列表普遍使用 `Row/Column/Stack`；登录角色区和事件筛选使用 `Flex`；新闻/事件详情顶栏用 `RelativeContainer`；我的页四个入口用 `GridRow` + `GridCol`。 |
| 实验四：样式与列表 | `@Styles` 链式、`@Extend`、`List`、`ForEach`、`divider`、`swipeAction` | `components/NewsCard.ets` 定义并使用 `@Styles newsCardSurface()`、`@Extend(Text) cardTitleStyle()/mutedTextStyle()`；首页 `List + ForEach + divider + swipeAction`，分类、事件、排行、列表页也使用 `List + ForEach`。 |
| 实验五：状态管理、页签与路由 | `@State`、`@Prop`、`@StorageProp/AppStorage`、`Tabs`、`router` | 页面状态大量使用 `@State`；`NewsCard/EventCard/CoverImage` 使用 `@Prop`；`HomePage` 与 `MinePage` 用 `@StorageProp('my-user')` 读取 `AppStorage`；`MainPage` 用不可滑动五页签 `Tabs` + `TabBarBuilder`；登录、详情、退出均使用 `router`。 |
| 实验六：动画与选择器 | `animateTo`、`keyframeAnimateTo`、`ImageAnimator`、菜单选择器弹窗 | 登录 Logo 使用 `UIContext.keyframeAnimateTo`；详情点赞按钮用两次 `animateTo` 完成缩放反馈；AI 思考状态用 `ImageAnimator` 循环帧；我的页字号设置用 `TextPickerDialog`。 |
| 实验七：网络与持久化 | HTTP GET/POST/PUT/DELETE、JSON、网络权限、`relationalStore` | `utils/HttpClient.ets` 实现 GET/POST/PUT/DELETE；`DataService.ets` GET 新闻/分类/事件/会话、POST 登录与 AI、PUT AI 反馈、DELETE 清空 AI 会话；模块声明 INTERNET 权限并配置 `network_config.json`；`LocalStore.ets` 用 `relationalStore` 持久化收藏与观看历史。 |
| 实验八：路由传参与状态保留 | `router` 带参详情、`getParams`、`find` 定位、`back` 返回保留状态 | 首页/分类/排行/搜索以 `RouteIdParams` 推入新闻详情；事件列表推入事件详情；详情用 `router.getParams()` 获取 id，事件详情用 `find` 定位，新闻详情用 `find` 读取缓存；`router.back()` 返回后主框架组件实例与搜索词、页签状态仍保留。 |

## 关键数据链路

```text
Login/Input
  -> AuthService.login
  -> HttpClient POST /auth/login
  -> AppStorage('my-user', 'auth-token')
  -> MainPage Tabs
  -> NewsService/EventService
  -> HttpClient GET /news /events /categories
  -> 成功：在线 JSON；失败：testdata 真实响应副本
  -> router params -> 详情 getParams + find
  -> LocalStore(relationalStore) 保存收藏/历史
  -> AiService POST /ai/chat/stream
  -> SSE meta/delta -> 回答与引用卡片；失败：localAiAnswer
```

## 降级策略

- 各内容页先装入本地真实副本，因此 API 响应前和断网时界面均不为空。
- 在线请求成功后替换为后端结果，并显示“实时/在线”状态；失败时显示“本地/离线”。
- 登录仅对五个演示账号在服务不可达时启用离线登录；错误账号密码不会降级放行。
- AI 在线回答必须同时解析到 `meta` 与 `delta` 才视为成功；否则生成本地来源型回答并明确标注“本地模拟回答/离线”。
