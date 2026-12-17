# 使用风险与免责声明 / Security

## 账号与服务条款

**使用本项目可能导致 Antigravity 访问权限被暂停。** 这是独立的非官方项目，与 Google 无隶属关系。本说明依据 2026 年 12 月 17 日查阅的公开条款，适用规则以你的账号协议和 Google 最新说明为准。

| 你可能关心的问题 | 实际情况 |
| --- | --- |
| 为什么签名有效仍有风险？ | 启动器不改写磁盘上的 Google 应用，但会通过本地调试管道，在内存中改动匹配的界面脚本以选择简中。社区回退会在页面中运行翻译代码、改动显示文本。两种方式都会改变客户端运行时的行为。 |
| 使用内置词典是否代表 Google 允许这样做？ | [附加服务条款第 6 条](https://antigravity.google/terms/)禁止修改或绕过 Antigravity 运行环境，允许通过受支持的接口使用未修改的运行环境。该条款和[官方 FAQ](https://antigravity.google/docs/faq/)均未明确豁免此类本地汉化。我们无法预判 Google 对本项目的认定或执行结果。 |
| 如果被认定违规会怎样？ | 按第 6 条，Google 可能暂停 Antigravity 访问权限，并提供申诉途径。Google 表示该条款所述的暂停不影响 Google 账号的其他服务。 |
| 公司或组织账号怎么办？ | 通过 Gemini for business 或 Google Cloud 使用服务时，请查阅组织签署的协议及内部软件政策，必要时先咨询管理员。 |

项目按 [MIT 许可](LICENSE) 以现状提供。维护者无法保证账号可用性、翻译准确性或未来版本兼容性。Google 和 Antigravity 的相关商标、客户端及内置文案归各自权利人所有。本项目许可仅涵盖相应的开源内容。请自行判断是否接受风险，避免在不能承受访问中断的账号或工作环境中使用。

## 如何停用

1. 如果曾单独启用本项目的更新后重启，请在源码目录运行 `bash scripts/handoff.sh disable`。默认安装不会开启这项功能。
2. 保存工作并等待任务完成，正常退出 Antigravity。下次直接打开 Google 原版 `Antigravity.app`。如需移除本项目，按 [README 的卸载步骤](README.md#升级与移除)操作。
3. 如果已收到访问限制通知，请遵循 Google 提供的申诉流程，不要在公开 Issue 中粘贴账号详情或完整通知。

## 本机安全与隐私

本项目独立于 Google。请从可信源码构建，保留 macOS 系统防护。若签名检查失败，请先检查原版来源。不要重签原版、移除隔离属性或关闭 Gatekeeper。

- 调试管道具有访问客户端内容的能力。此实现只为其启动的子进程建立管道，使用版本固定的本地界面脚本，并限制处理时间。项目不提供对外调试端口或远程控制接口。
- 启动器不上传对话或诊断数据。社区回退需要在本机读取界面 DOM。请核对敏感操作的原文。原版自己的网络行为仍由原版控制。
- 自动重新打开功能默认关闭。它有权限请求刚升级的客户端退出。严格匹配版本、时间和签名仍不能排除全部竞态，请根据工作负载决定是否开启。
- 不要分享构建目录、应用包、个人路径、账户地址、完整日志、网页请求头或任何令牌。

## Risk notice and opt-out

This independent project is unaffiliated with Google. The launcher uses a local debugging pipe to change a UI script in memory or apply community translations to the page. The Google app stays signed on disk. Both modes change runtime behavior.

[Section 6 of the Antigravity Additional Terms](https://antigravity.google/terms/) prohibits modifying or bypassing the runtime. The [official FAQ](https://antigravity.google/docs/faq/) describes supported interfaces for the unmodified runtime. Neither expressly exempts this method of localization. If Google considers it a violation, it may suspend Antigravity access. Section 6 provides for appeals and says this suspension does not affect the broader Google account. Business and Cloud users should check their organization's agreement. Review current terms before use. This project is provided as is under the [MIT license](LICENSE).

To stop using the launcher, run `bash scripts/handoff.sh disable` from the project directory only if you enabled automatic relaunch. Save your work, wait for tasks to finish, quit Antigravity and open the original Google app directly. See [removal instructions](README.en.md#support-and-updates).

## 安全问题反馈 / Reporting

请勿公开敏感信息。若可用，优先通过 GitHub 私密漏洞报告联系维护者。

To report a security issue, use GitHub private vulnerability reporting if available. Otherwise open a minimal issue requesting a private contact channel without exploit details or personal data. Include the affected release and operating system. This project does not ask for passwords or session credentials.
