# 红笺（HongJian）

第三方小红书浏览客户端 · iOS 原生 SwiftUI 界面 + WKWebView 网页内容层，致敬开源 Android 项目 [Batared](https://github.com/XiaoshengTongxue/Batared)（Apache-2.0）的交互思路。

- 底栏：首页 / 搜索 / 消息 / 我（悬浮液态玻璃胶囊）
- 首页：小红书网页推荐流（WKWebView）
- 搜索：原生专注搜索首页 + 最近搜索 + 网页搜索结果
- 设置：16 种系统色主题、深浅色、自定义颜色、护眼模式（5%–60% 强度 + 颜色）、屏蔽关键词、推广过滤、专注模式、清除登录/缓存
- 非官方客户端，不提供内容，不绕过官方登录/权限/地区限制

## 构建

GitHub Actions：推送 main 分支自动触发 `Build unsigned IPA`，产物 `HongJian-unsigned.ipa`。
