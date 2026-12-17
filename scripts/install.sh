#!/bin/bash
# Install only the launcher built by this checkout, never the Google app.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname -s) == Darwin && $EUID -ne 0 ]] || exit 2
[[ $# == 0 || ( $# == 1 && $1 == --first-install ) ]] || exit 2
name='Antigravity Native ZH.app'
id=io.github.jchen0102.antigravity-native-zh
src="$PWD/build/$name"
dst="$HOME/Applications/$name"
[[ ! -L "$src" && ! -L "$dst" && ! -L "$HOME/Applications" ]] || exit 1
if [[ ${1-} == --first-install && -e "$dst" ]]; then
  echo 'Existing launcher found. No changes made.' >&2
  exit 1
fi
if [[ -f "$HOME/Library/LaunchAgents/$id.handoff.plist" ]]; then
  echo 'Run bash scripts/handoff.sh disable before replacing the launcher.' >&2
  exit 1
fi
if /usr/bin/pgrep -x NativeZH >/dev/null; then
  echo 'Please quit Native ZH before updating it.' >&2
  exit 1
fi
for app in "$src" "$dst"; do
  [[ "$app" == "$dst" && ! -e "$app" ]] && continue
  /usr/bin/codesign --verify --strict --deep -R="identifier \"$id\"" "$app"
done
mkdir -p "$HOME/Applications"
stage=$(mktemp -d "$HOME/Applications/.native-zh.XXXXXXXX")
trap 'rm -rf -- "$stage"' EXIT
ditto "$src" "$stage/$name"
codesign --verify --strict --deep "$stage/$name"
if [[ ${1-} == --first-install ]]; then
  # Move into the parent, never inside an existing .app or over a prior install.
  mv -n "$stage/$name" "$HOME/Applications/"
  [[ ! -e "$stage/$name" ]] || { echo 'Another installation appeared.' >&2; exit 1; }
  echo "Installed $dst"
  exit 0
fi
if [[ -e "$dst" ]]; then mv "$dst" "$stage/old"; fi
if ! mv "$stage/$name" "$dst"; then
  if [[ -e "$stage/old" ]]; then mv "$stage/old" "$dst" || { trap - EXIT; echo "Backup: $stage/old" >&2; }; fi
  exit 1
fi
echo "Installed $dst"
