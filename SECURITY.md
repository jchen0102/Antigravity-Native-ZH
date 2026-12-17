# 安全与隐私 / Security

本项目独立于 Google。请从可信源码构建，保留 macOS 系统防护。若签名检查失败，请先检查原版来源。不要重签原版、移除隔离属性或关闭 Gatekeeper。

- 调试管道具有访问客户端内容的能力。此实现只为其启动的子进程建立管道，使用版本固定的本地界面脚本，并限制处理时间。项目不提供对外调试端口或远程控制接口。
- 启动器不上传对话或诊断数据。社区回退需要在本机读取界面 DOM。请核对敏感操作的原文。原版自己的网络行为仍由原版控制。
- 自动重新打开功能默认关闭。它有权限请求刚升级的客户端退出。严格匹配版本、时间和签名仍不能排除全部竞态，请根据工作负载决定是否开启。
- 不要分享构建目录、应用包、个人路径、账户地址、完整日志、网页请求头或任何令牌。

To report a security issue, use GitHub private vulnerability reporting if available. Otherwise open a minimal issue requesting a private contact channel without exploit details or personal data. Include the affected release and operating system. This project does not ask for passwords or session credentials.
