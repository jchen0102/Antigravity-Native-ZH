<p align="center"><img src="docs/icon.png" width="104" alt="Antigravity Native ZH" /></p>

<h1 align="center">Antigravity Native ZH</h1>

<p align="center"><strong>Antigravity macOS 汉化 · 优先使用内置简体中文，保留原版签名和更新设置</strong></p>
<p align="center">
  <a href="https://github.com/jchen0102/Antigravity-Native-ZH/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/jchen0102/Antigravity-Native-ZH/actions/workflows/ci.yml/badge.svg"></a>
  <img alt="macOS 13+" src="https://img.shields.io/badge/macOS-13%2B-155364">
  <img alt="Node.js 22+" src="https://img.shields.io/badge/Node.js-22%2B-137559">
  <a href="LICENSE"><img alt="MIT" src="https://img.shields.io/badge/license-MIT-486077"></a>
</p>
<p align="center">简体中文 · <a href="README.en.md">English</a> · <a href="docs/design.md">工作原理</a> · <a href="CHANGELOG.md">更新记录</a></p>

> [!WARNING]
> **安装前请了解账号风险。** 这是非官方实验项目，与 Google 无隶属关系。启动器保留原版应用和签名，但会通过本地调试管道在内存中修改界面脚本，或在页面中应用社区翻译。
>
> [Google Antigravity 附加服务条款第 6 条](https://antigravity.google/terms/)禁止修改或绕过运行环境。Google 未明确豁免这类界面汉化。若被认定违规，**Antigravity 访问权限可能被暂停**。如需避免这项风险，请直接使用 Google 原版。详见[风险、隐私与停用方式](SECURITY.md)。

**首次安装** · 阅读风险说明后，可将下面的提示交给能操作你 Mac 的编程 Agent，或 [下载 v0.1.3 源码 ZIP](https://github.com/jchen0102/Antigravity-Native-ZH/archive/refs/tags/v0.1.3.zip)，解压后双击 `Install.command`。

```text
请阅读 https://github.com/jchen0102/Antigravity-Native-ZH/blob/main/AGENTS.md
先说明运行时修改和 Antigravity 权限暂停风险。经我确认后，在我的 Mac 上安装并验证 v0.1.3。
保留原版签名、更新设置和当前会话，不启用后台重启。最后报告实际语言状态。
```

需要 macOS 13+、Google Antigravity 桌面原版、Node.js 22+ 和 Xcode Command Line Tools。[Agent 安装说明](AGENTS.md) · [手动构建](#从源码安装) · [卸载](#升级与移除)

**安装后看哪里？** 点击菜单栏 **文** 查看最近一次检测结果。若 Antigravity 正在运行，安装器会保留当前窗口。等任务结束后正常退出，再打开 `~/Applications/Antigravity Native ZH.app`。想恢复原来的语言行为，退出后直接打开 Google 原版即可。

## 适配范围

| 客户端状态 | 启动表现 |
| --- | --- |
| macOS 2.41.2 / 2.42.0 / 2.43.0，版本、应用资源和界面脚本均匹配 | 优先加载 Google 内置简中词典 |
| 未知版本、脚本变动或启动时机不匹配 | 保留原始脚本。主界面仍为英文时尝试社区翻译 |
| 原版已是中文 | 保留中文界面，避免叠加社区翻译 |
| Google 签名或 Gatekeeper 校验失败 | 停止启动，提示检查原版安装 |

`2.41.2` Apple Silicon 正式版已完成原型实机与公开版校验；`2.42.0` 和 `2.43.0` Apple Silicon 正式版已核对应用资源、内置 `zh-CN.json` 词典及 `main.js` 内存替换结果，并通过本机构建与隔离测试（Intel、其他版本及未来跨版本更新仍需验证）。部分原生菜单、远程窗口、插件和产品名称可能保留英文。

## 三个项目怎么选

| 你想做什么 | 对应项目 |
| --- | --- |
| 在 Mac 上优先用 Google 内置的 `zh-CN.json`，保留签名和更新 | 本项目。匹配时在内存中选择简中，不替换应用文件 |
| 在 Windows 使用客户端自带的中文语言包 | [Antigravity-ZH](https://github.com/a3974892-cmd/Antigravity-ZH)，提供 Windows 安装与还原工具 |
| 使用社区持续维护的词典、完整汉化或跨平台工具 | [Antigravity-Chinese-Localization](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization)，也提供 macOS 免改包启动方式 |

**为什么还有英文？** 内置词典覆盖有限。原生模式下，部分布局卡片和 Remote 等仍可能是英文。本项目只在主界面确认为英文时尝试社区翻译，不会在中文页面逐条补译。已有其他中文启动器可保留，每次只用一个入口打开客户端。

## 从源码安装

直接跳到这里的读者，请先阅读[使用风险与免责声明](SECURITY.md)。签名检查和构建测试无法判定账号是否符合服务条款。

先安装 [Google Antigravity 桌面版](https://antigravity.google/download)、Xcode Command Line Tools 和可信来源的 [Node.js 22+](https://nodejs.org/)。无需 sudo 或 npm 第三方依赖。请在可信的源码目录运行命令，保留 macOS 安全防护。

**首次安装** 可在终端复制下面一行。它固定到 v0.1.3，检查环境、运行测试、构建并安装。仅在原版未运行时请求打开，不会覆盖已有启动器。

```bash
git clone --depth 1 --branch v0.1.3 https://github.com/jchen0102/Antigravity-Native-ZH.git Antigravity-Native-ZH-v0.1.3 && cd Antigravity-Native-ZH-v0.1.3 && bash Install.command
```

在已下载的源码目录里，运行 `bash Install.command --check` 只检查环境，运行 `bash Install.command --install-only` 安装但不打开应用。**需要逐步构建或参与开发** 时，可使用下面的主分支流程。

```bash
git clone https://github.com/jchen0102/Antigravity-Native-ZH.git &&
cd Antigravity-Native-ZH &&
npm run doctor &&
npm test &&
npm run build &&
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

更新本项目时，先停用本项目已开启的接管功能，退出启动器。使用 ZIP 或固定版本的用户请下载新版本源码到独立目录，使用主分支的用户可执行 `git pull --ff-only`。在更新后的目录运行 `npm run doctor && npm test && npm run build && bash scripts/install.sh`。需要接管时重新启用，以更新本机指纹。

彻底移除时，先正常退出，再从源码目录执行以下命令。它将停用本项目的接管功能，并把本项目的启动器移入废纸篓。Google 客户端、其他中文启动器和对话数据保持原样。

```bash
bash scripts/uninstall.sh
```

## 参与和致谢

欢迎提交[版本兼容反馈](https://github.com/jchen0102/Antigravity-Native-ZH/issues/new/choose)或阅读[贡献指南](CONTRIBUTING.md)。请勿上传客户端文件、账号信息或对话日志。

- [Antigravity-Chinese-Localization](https://github.com/antigravity-cn-community/Antigravity-Chinese-Localization) 提供社区词典、界面翻译和管道处理的基础。衍生部分保留[上游 MIT 许可](vendor/community/LICENSE)。
- [Antigravity-ZH](https://github.com/a3974892-cmd/Antigravity-ZH) 对内置语言包的探索启发了原生模式。本仓库没有复制其 Windows 脚本。
- 本项目代码采用 [MIT 许可](LICENSE)。不分发 Google 客户端、完整界面脚本或官方词典。
- Google、Antigravity 及相关商标和产品资源的权利归各自权利人所有。本项目按现状提供，使用前请自行评估[条款与风险](SECURITY.md)。
