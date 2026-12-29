# 运行截图清单

当前环境已实际启动 Pura 90 Pro 模拟器并进入系统锁屏，截图保存在 `00-environment-emulator-lock.png`。由于宿主可用内存过低，模拟器在冷启动阶段多次自动退出，HDC 未能注册设备，无法安装 HAP、执行点击或采集应用页面截图。

以下九张为待设备恢复后补齐的验收截图，不使用静态设计稿或合成图冒充运行截图：

- [ ] `01-login.png`：登录页，显示预填普通用户与五角色选择
- [ ] `02-home.png`：首页，显示搜索栏、8 条轮播、热度入口与新闻列表
- [ ] `03-category.png`：分类页，显示横向 10 页签与分类新闻
- [ ] `04-news-detail.png`：新闻详情，显示双图、正文、相关新闻与收藏栏
- [ ] `05-events.png`：事件页，显示状态筛选与不同颜色标签
- [ ] `06-event-detail.png`：事件详情，显示背景、最新进展、时间线、关联新闻
- [ ] `07-ai-chat.png`：AI 问答，显示提问、回答与引用来源卡片
- [ ] `08-mine.png`：我的页，显示用户身份、角色区和 GridRow 导航
- [ ] `09-logout-login.png`：退出后登录页，系统返回键不能回到主框架

在内存充足的机器上可执行：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\build.ps1
# 用 DevEco Studio 启动模拟器/真机并运行 entry，或使用 hdc 安装：
hdc install releases\NewsEventTong-debug-unsigned.hap
```

unsigned 包在部分真机或正式模拟器镜像上不可直接安装，此时请从 DevEco Studio 使用自动签名运行。
