#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $# == 0 && $(uname -s) == Darwin && $EUID -ne 0 ]] || exit 2
name='Antigravity Native ZH.app'
app="$HOME/Applications/$name"
[[ ! -L "$HOME/Applications" && ! -L "$app" ]] || exit 1
if /usr/bin/pgrep -x NativeZH >/dev/null; then
  echo 'Please quit Native ZH before uninstalling.' >&2
  exit 1
fi
if [[ -d "$app" ]]; then
  [[ $(plutil -extract CFBundleIdentifier raw "$app/Contents/Info.plist") == io.github.jchen0102.antigravity-native-zh ]] || exit 1
fi
bash scripts/handoff.sh disable
if [[ -d "$app" ]]; then
  mkdir -p "$HOME/.Trash"
  mv "$app" "$HOME/.Trash/Antigravity Native ZH-$(uuidgen).app"
fi
