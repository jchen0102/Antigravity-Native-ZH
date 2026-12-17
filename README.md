<p align="center"><img src="docs/icon.png" width="104" alt="Antigravity Native ZH" /></p>

<h1 align="center">Antigravity Native ZH</h1>

<p align="center"><strong>让 Mac 上的 Antigravity 优先使用内置简体中文</strong></p>
<p align="center">
  <a href="https://github.com/jchen0102/Antigravity-Native-ZH/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/jchen0102/Antigravity-Native-ZH/actions/workflows/ci.yml/badge.svg"></a>
  <img alt="macOS 13+" src="https://img.shields.io/badge/macOS-13%2B-155364">
  <img alt="Node.js 22+" src="https://img.shields.io/badge/Node.js-22%2B-137559">
  <a href="LICENSE"><img alt="MIT" src="https://img.shields.io/badge/license-MIT-486077"></a>
</p>
<p align="center">简体中文 · <a href="README.en.md">English</a> · <a href="docs/design.md">工作原理</a> · <a href="CHANGELOG.md">更新记录</a></p>

双击独立启动器，打开你已安装的 Google Antigravity。对已验证的版本，启动器会在本次启动中让界面加载自带的 `zh-CN.json`。你可以继续使用原来的账号和工作区。正常退出后直接打开 Google 原版，即可恢复原来的语言行为。

> [!IMPORTANT]
> 非官方实验项目，与 Google 无隶属关系。启动器使用本地调试管道，在内存中调整匹配的界面脚本。它不会覆盖或重签 Google 应用，也不修改官方更新设置。请在使用前阅读[安全边界](SECURITY.md)。

## 适配范围

| 客户端状态 | 启动表现 |
| --- | --- |
| macOS 2.41.2，版本、应用资源和界面脚本均匹配 | 优先加载 Google 内置简中词典 |
| 未知版本、脚本变动或启动时机不匹配 | 保留原始脚本。主界面仍为英文时尝试社区翻译 |
| 原版已是中文 | 保留中文界面，避免叠加社区翻译 |
| Google 签名或 Gatekeeper 校验失败 | 停止启动，提示检查原版安装 |

在 Apple Silicon 的正式版 2.41.2 上，原型已验证内置词典加载、简中界面和社区回退。公开版已核对该版本的语言修改结果，并通过本机构建与隔离测试。Intel、其他版本及未来真实升级仍需验证。部分原生菜单、远程窗口、插件和产品名称可能保留英文。

## 从源码安装

需要 macOS 13+、[Google Antigravity 桌面版](https://antigravity.google/download)、Xcode Command Line Tools 和可信来源的 [Node.js 22+](https://nodejs.org/)。无需 sudo 或 npm 第三方依赖。

```bash
git clone https://github.com/jchen0102/Antigravity-Native-ZH.git
cd Antigravity-Native-ZH
npm run doctor
npm test
npm run build
bash scripts/install.sh
```

1. `doctor` 只读检查原版，先查找 `/Applications/Antigravity.app`，然后查找 `~/Applications/Antigravity.app`。
2. 保存工作并等待任务完成。若 Antigravity 正在运行，用 **⌘Q** 正常退出。
3. 打开 `~/Applications/Antigravity Native ZH.app`。也可以直接运行下面的命令。

```bash
open "$HOME/Applications/Antigravity Native ZH.app"
```

点击 macOS 菜单栏的 **文** 可查看最近一次检测结果。**原生简体中文** 表示内置词典请求、语言接口和预期文案均已确认。**社区翻译** 表示启用了本地社区词典。多个窗口时，结果只代表最近检测到的窗口。

只想临时试用时，跳过安装步骤，直接打开 `build/Antigravity Native ZH.app`。构建产物绑定本机 Node.js 的实际路径和指纹，请勿把生成的应用复制到另一台 Mac。更换 Node.js 后请重新构建并安装。

## 官方更新与可选重启

Google 原版继续负责下载和安装更新。升级后如果恢复英文，等待任务完成后退出，再从中文启动器打开即可。**保留官方自动更新，不等于未来每个版本都能自动适配中文。**

希望在官方更新器重新打开应用后切换回中文启动器，可以单独启用下方功能。默认关闭，只支持安装到上述用户目录的启动器。它会添加用户级 LaunchAgent，依据本机 ShipIt 安装记录判断是否发生了升级。满足条件时会请求正常退出刚重启的原版，再从中文启动器打开。它不会强制结束进程。若已有其他接管程序，或不希望应用自动重启，请保持关闭。

| 操作 | 在源码目录中执行 |
| --- | --- |
| 启用 | `bash scripts/handoff.sh enable` |
| 查看状态 | `bash scripts/handoff.sh status` |
| 停用 | `bash scripts/handoff.sh disable` |

检测到重复监听、签名不匹配或用户已开始操作时，可能跳过本次切换。详见[触发条件与限制](docs/design.md)。

## 升级与移除

更新本项目时，先停用已开启的接管功能，退出启动器，再执行 `git pull --ff-only`、`npm run build`、`bash scripts/install.sh`。需要接管时重新启用，以更新本机指纹。

彻底移除时，先正常退出，再从源码目录执行以下命令。它将停用本项目的接管功能，并把本项目的启动器移入废纸篓。Google 客户端、其他中文启动器和对话数据保持原样。

```bash
bash scripts/uninstall.sh
```

## 参与和致谢

欢迎提交[版本兼容反馈](https://github.com/jchen0102/Antigravity-Native-ZH/issues/new/choose)或阅读[贡献指南](CONTRIBUTING.md)。请勿上传客户端文件、账号信息或对话日志。

- [Antigravity-Chinese-Localization](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization) 提供社区词典、界面翻译和管道处理的基础。衍生部分保留[上游 MIT 许可](vendor/community/LICENSE)。
- [Antigravity-ZH](https://github.com/a3974892-cmd/Antigravity-ZH) 对内置语言包的探索启发了原生模式。本仓库没有复制其 Windows 脚本。
- 本项目代码采用 [MIT 许可](LICENSE)。不分发 Google 客户端、完整界面脚本或官方词典。
