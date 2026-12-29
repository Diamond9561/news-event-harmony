# 版本 1.2 修复与复验报告

基线：`1.1`（`2e8f14e`）。本版处理轮播箭头实际定位错误与 AI 问答一直停留在检索状态两项问题。

## 问题 1：轮播箭头位置错误

### 根因

1.1 在普通 `Stack` 中使用子节点的 `.align(Alignment.TopStart/TopEnd)` 并叠加边距。该写法在当前渲染链路中没有形成稳定的左右锚点，两个按钮最终落到轮播中央区域并相互重叠；同时标题区域没有为两侧按钮预留横向安全区。

### 修改

- 将轮播容器改为 `RelativeContainer`，为 `Swiper`、上一张按钮、下一张按钮分别设置明确 id。
- 左箭头使用 `left = HorizontalAlign.Start` 与 `center = VerticalAlign.Center`，右箭头使用 `right = HorizontalAlign.End` 与 `center = VerticalAlign.Center`，不再依赖顶部对齐加边距。
- 两侧按钮距外容器左右各 22vp，宽度 34vp，垂直方向位于 208vp 轮播区域中心。
- 新闻卡片标题/标签区域的左右内边距从 16/34 调整为 50/50，为按钮留出独立侧栏。箭头与文字在横向上不重合，因此箭头垂直居中时也不会遮挡标题。
- 两个按钮仍是 `Swiper` 外部兄弟节点，位于按钮自身的点击路径中；不会触发 `carouselCard` 的详情跳转。
- 保留 `SwiperController.showPrevious()/showNext()` 与 `loop(true)`，首尾可循环。

### 复验

- `scripts/verify_1_2.js` 检查左右箭头的 RelativeContainer 锚点、垂直 center、标题 50vp 侧栏、控制器翻页调用及兄弟结构全部通过。
- ArkTS 编译通过。

## 问题 2：AI 问答一直停留在检索状态

### 本地复现与分段诊断

按原流程使用快捷问题「算力枢纽有什么最新进展？」执行诊断：

- 登录接口耗时约 123 ms。
- SSE 响应头/首块约 4.92 秒到达。
- 完整流在约 4.948 秒结束，共收到 2 个数据块。
- 流中包含 `meta`、多个 `delta`、`done=true`，生成 258 字回答和 5 条引用来源。

因此**不是后端接口慢，也不是 SSE 内容缺失**。同时，原 `parseAiStream()` 只在完整字符串返回后做同步字符串切分，解析函数本身没有等待或循环，**不是解析器卡住**。

### 根因

旧客户端把 `text/event-stream` 响应当作普通一次性响应处理：

1. 调用非流式 `http.request()` 并设置 `expectDataType=STRING`，等待 Promise 一次性返回完整响应。
2. `readTimeout` 设置为 35 秒，大于界面期望；没有独立的 15 秒业务截止时间。
3. `http.request()` 对分块事件流不暴露 `dataReceive/dataEnd`，在设备网络栈中可能长时间保持 pending；`AiService.ask()` 的 `await` 不返回，`AiPage` 的 `catch` 和 `finally` 都不会执行，所以界面一直显示“正在检索/正在理解”。

即使连接失败，旧配置也要等连接或 35 秒读超时后才有机会降级，无法满足 15 秒内结束等待的要求。

### 修改

- `HttpClient` 新增 `postEventStream()`，改用 SDK 专用于分块响应的 `requestInStream()`。
- 监听 `dataReceive`，用 `util.TextDecoder.decodeWithStream()` 按 UTF-8 分片解码并累计 SSE 文本。
- 监听 `dataEnd`；同时检测 `event:done` 或 `"done":true`，即使连接未立刻关闭也能提前完成。
- 增加独立的 15 秒 `setTimeout` 硬截止时间；超时后立即设置 settled、清理定时器、调用 `request.destroy()` 并 reject，保证只结算一次。
- `connectTimeout` 为 4.5 秒，流读取超时同样使用 15 秒，避免无限 pending。
- AI 专用 SSE 解析器移到纯 ArkTS 模块 `AiStreamParser.ets`，可被单元测试直接验证。
- 远端请求超时、断网、非 2xx 或解析失败时，`AiService.ask()` 立即使用随包 `MOCK_NEWS` 生成 `localAiAnswer`，不再额外等待第二次新闻网络请求。
- 本地回答返回 `offline=true`、`mode=LOCAL_FALLBACK`，AI 页面显示“本地模拟回答 / 离线”标记；`finally` 必定把 `isAsking` 恢复为 false，转圈会结束。

### 复验

- 单元测试 #18：完整 SSE 能解析出增量回答、sessionId、messageId 与引用新闻。
- 单元测试 #19：`event:done` 能被识别并提前结束等待。
- 专项回归确认 `requestInStream`、`dataReceive`、`dataEnd`、done 检测、15 秒定时器、请求销毁、立即本地降级和离线 UI 标记均存在。
- 后端实测 SSE 在 4.948 秒完成且引用完整，小于客户端 15 秒截止时间。
- 超时后立即降级由编译、结构回归与纯解析测试覆盖；设备端实际等待 15 秒的触摸场景仍受当前模拟器 HDC 环境限制。

## 版本验证汇总

- 构建：`BUILD SUCCESSFUL`，版本 `1.2.0`。
- 单元测试：19/19 通过。
- 1.2 专项回归：2/2 通过。
- 后端 SSE 诊断：4.948 秒完成，5 条引用。
- 未验证项：当前宿主机模拟器仍无法稳定注册 HDC，未在设备上实际点击箭头或等待一次真实 15 秒超时；本报告未将该部分标为人工验证通过。
