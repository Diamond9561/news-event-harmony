# 版本 1.4 修复与复验报告

基线：`1.3`（`87e607f`）。本版只处理补充反馈中的轮播箭头几何与视觉问题，数据页和其余功能保持不变。

## 根因

1.3 将圆形按钮距外容器左右各设 12vp，但 `Swiper` 的新闻卡片还有左右各 16vp 内边距。34vp 圆的左边界 `12`、右边界 `46`，会跨过图片左边界 `16`，导致圆的一部分落在图片之外。

同时，直接使用 `Button('‹')` 的文字字体与垂直对齐属性，字形基线由按钮内部默认布局决定，不能保证可见笔画位于圆心；`#8014213D` 仍保留约 50% alpha。

## 修改

- Swiper 图片边界：左右内边距 16vp。
- 圆形按钮：直径 34vp，改为距外容器左右各 32vp。
  - 左圆边界：`[32, 66]`
  - 图片左边界：`16`
  - 圆整体位于图片内侧，距图片左边缘 16vp；右侧完全对称。
- 垂直位置保持 `top=81`：
  - 圆心 Y = `81 + 34 / 2 = 98`
  - 卡片中心 Y = `196 / 2 = 98`
- 标题区域左右安全内边距从 50vp 增加到 64vp，为内移后的圆形按钮保留间距。
- 背景透明度改为 `#4D14213D`，alpha 为 0x4D/255 ≈ 30.2%，比 1.3 的 50% 更透明；描边改为更淡的 `#40FFFFFF`。
- 箭头不再使用 `Button('‹')` 文本构造，改为无文本的自定义圆形 `Button`：
  - 内部使用全宽全高 `Stack({ alignContent: Alignment.Center })`。
  - 符号使用 30vp 行高和显式居中。
  - 增加 `translate({ x: 0, y: -1 })` 补偿字体基线，使可见箭头笔画落在圆心。
- 箭头仍位于 `Swiper` 外部兄弟层，保留 `showPrevious()/showNext()`、循环翻页和“不进入详情”的点击隔离。

## 复验

`node scripts\verify_1_4.js`：

```text
PASS 1.4 left circle bounds=[32,66] inside image starting at 16
PASS 1.4 circle centerY=98, card centerY=98
PASS 1.4 circle alpha=0.302 (30.2%), more transparent than 1.3
PASS 1.4 arrow glyphs use full-size centered stacks with baseline optical correction and keep click actions
```

同时运行 1.3 数据页回归：AI 页签保持移除，四类图表、真实接口数字和 Top10 路由未受影响。

## 版本验证汇总

- 构建：`BUILD SUCCESSFUL`，版本 `1.4.0`（versionCode `1004000`）。
- 单元测试：22/22 通过。
- 1.4 圆形边界、垂直中心、透明度和符号居中专项检查：4/4 通过。
- 未验证项：当前宿主模拟器仍无法稳定注册 HDC，因此未在设备上目视最终像素效果；几何边界、中心计算、透明 alpha、组件结构与编译均已自动核验。
