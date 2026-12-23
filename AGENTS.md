# 给安装 Agent 的操作说明

仅在用户要求在本机安装或启用 Antigravity 中文界面时执行安装。只读咨询、代码开发或审阅仓库时不要安装。以用户授权和运行环境的权限为准。

## 安装前的风险提示

向用户说明本项目独立于 Google。启动器虽然不改写磁盘上的原版，仍会在运行时改动界面脚本或页面。[Google Antigravity 附加服务条款第 6 条](https://antigravity.google/terms/)禁止修改或绕过运行环境，未明确豁免此类汉化。若被认定违规，Antigravity 访问权限可能暂停。可选择直接使用原版。

用户了解上述风险并确认继续后再安装或启动。只读检查无需安装。不得把签名有效、测试通过或内置词典可用描述为 Google 认可或账号安全保证。安装旧版时，请同时阅读[当前风险说明](https://github.com/jchen0102/Antigravity-Native-ZH/blob/main/SECURITY.md)，旧版压缩包中的文档可能较早。

本项目是独立的 macOS 桌面启动器，依赖本地调试管道。安装目标是 `~/Applications/Antigravity Native ZH.app`。保持 Google 应用、官方更新、其他中文启动器、用户资料及后台任务原样。不要使用 sudo、重签原版、关闭系统防护或强制退出应用。

## 1. 选择环境

- 需要在用户的 Mac 上执行，要求 macOS 13+、Google Antigravity 桌面原版、Xcode Command Line Tools 和 Node.js 22+。在云端沙盒、Windows、Linux、网页端和其他 IDE 中不能用本项目安装到用户的 Mac。
- 先检查 `uname -s`、`sw_vers -productVersion`、`xcode-select -p` 和 `node -v`。缺少依赖时说明缺什么，未获授权不要代装。官方来源有 [Antigravity](https://antigravity.google/download) 和 [Node.js](https://nodejs.org/)。
- 使用下方固定版本。若已有可信的同版本干净源码，可在该目录继续。不要覆盖、清理或切换别人已有的工作目录。下面的命令会在当前可写目录新建源码目录，保留它用于诊断和卸载。

```bash
git clone --depth 1 --branch v0.1.3 https://github.com/jchen0102/Antigravity-Native-ZH.git Antigravity-Native-ZH-v0.1.3 &&
cd Antigravity-Native-ZH-v0.1.3 &&
git describe --tags --exact-match
```

## 2. 检查并安装

确认命令成功且输出 `v0.1.3`。以下命令都在该源码目录中运行。阅读 [安全说明](SECURITY.md)、[入口](Install.command) 和 [安装脚本](scripts/install.sh)。无需 `npm install`。先做只读检查。

```bash
bash Install.command --check
```

仅当退出码为 0 且输出 `RESULT=ready` 才继续。检查失败时停止并说明原因。若已经安装，保留现状，按用户需求参考 [README](README.md) 的升级说明。只做诊断时到此结束。

| 场景 | 选一条运行 |
| --- | --- |
| 用户授权安装并使用中文，且当前会话独立于 Antigravity | `bash Install.command` |
| Agent 自己运行在 Antigravity 里、用户只要求安装或不确定能否打开窗口 | `bash Install.command --install-only` |

入口会重新核验原版、测试、构建和首次安装。不要在失败后改用低层脚本覆盖目标。不要自行启用 `scripts/handoff.sh`。若会话、窗口或后台任务仍在运行，留给用户保存工作并正常退出，不要替用户结束进程。

## 3. 验收与回复

先检查退出码，再判断最后的结果。出现错误时保留错误摘要，勿上传路径、账号、日志或对话。

| 输出 | 应报告的状态 |
| --- | --- |
| `RESULT=installed` | 已安装，尚未请求启动 |
| `RESULT=deferred` | 已安装，检测到原版在运行或无法确认空闲，已保留会话 |
| `RESULT=launch-requested` | 已请求启动，仍需验证语言 |

前两种情况请说明，下次正常退出 Antigravity 后，打开 `~/Applications/Antigravity Native ZH.app`。如果允许检查界面，只查看 macOS 菜单栏 **文** 的最近检测结果，无需读取对话。显示 **原生简体中文** 才能报告内置语言生效，显示 **社区翻译** 就如实报告社区回退。未能读取、来源未确认或仍在检测时报告「尚未确认」，不要把安装成功当作汉化成功。

最后告知客户端版本、检测结果和下一步。正常退出后直接打开 Google 原版即可恢复常规启动方式。仅在用户要求移除本项目时使用 `bash scripts/uninstall.sh`。
