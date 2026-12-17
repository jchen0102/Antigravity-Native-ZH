#!/bin/bash
# Finder and agent entry point for a first installation. No downloads or update services.
set -euo pipefail
cd "$(dirname "$0")"

fail() { printf '%s\n' "$1" >&2; exit 1; }
usage() { echo 'Usage: bash Install.command [--check | --install-only | --help]'; }
[[ $# -le 1 ]] || { usage >&2; exit 2; }
case "${1-}" in
  '') mode=open ;;
  --check) mode=check ;;
  --install-only) mode=install ;;
  --help) usage; exit 0 ;;
  *) usage >&2; exit 2 ;;
esac

[[ $(uname -s) == Darwin ]] || fail '只支持 macOS 桌面版。'
[[ $EUID -ne 0 ]] || fail '请使用普通用户运行，无需 sudo。'
version=$(/usr/bin/sw_vers -productVersion)
[[ ${version%%.*} -ge 13 ]] || fail '需要 macOS 13 或更高版本。'
[[ "$HOME" == /* && "$HOME" != / && -d "$HOME" ]] || fail '用户目录不可用。'
command -v node >/dev/null && node -e 'process.exit(Number(process.versions.node.split(".")[0]) >= 22 ? 0 : 1)' ||
  fail '请先安装可信的 Node.js 22+，再在能运行 node 的终端重试。'
/usr/bin/xcode-select -p >/dev/null 2>&1 && /usr/bin/xcrun --find swiftc >/dev/null 2>&1 ||
  fail '请先安装 Xcode Command Line Tools。'

echo '检查 Google Antigravity 原版和本机构建环境…'
node src/doctor.cjs
dest="$HOME/Applications/Antigravity Native ZH.app"
agent="$HOME/Library/LaunchAgents/io.github.jchen0102.antigravity-native-zh.handoff.plist"
[[ ! -L "$HOME/Applications" ]] || fail 'Applications 是符号链接，已停止。'
[[ ! -e "$dest" && ! -L "$dest" ]] || fail '目标已存在，未覆盖。请查看 README 的升级说明。'
[[ ! -e "$agent" && ! -L "$agent" ]] || fail '检测到本项目已有更新任务，未修改。请查看 README 的升级说明。'
if [[ $mode == check ]]; then
  echo 'RESULT=ready'
  exit 0
fi

echo '运行测试并在本机构建独立启动器…'
node --test tests/*.test.cjs
bash scripts/test-macos.sh
bash scripts/build.sh
bash scripts/install.sh --first-install
echo '已安装到 ~/Applications/Antigravity Native ZH.app。没有启用更新后自动重启。'
if [[ $mode == install ]]; then
  echo 'RESULT=installed'
  exit 0
fi

# Never interrupt an active session. The app itself checks again at launch.
if /usr/bin/pgrep -x -u "$EUID" Antigravity >/dev/null; then
  echo 'Antigravity 正在运行。请在任务结束后正常退出，再打开新启动器。'
  echo 'RESULT=deferred'
  exit 0
else
  rc=$?
  if [[ $rc != 1 ]]; then
    echo '无法确定 Antigravity 是否正在运行，请稍后手动打开启动器。'
    echo 'RESULT=deferred'
    exit 0
  fi
fi
/usr/bin/open "$dest"
echo '已请求启动。点击菜单栏「文」检查最近检测到的语言模式。'
echo 'RESULT=launch-requested'
