#!/bin/bash
# Exercise the scripts in a disposable home. Never register a LaunchAgent or run an actual app.
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname -s) == Darwin ]] || exit 1
root=$(mktemp -d "$PWD/build/lifecycle.XXXXXXXX")
trap 'rm -rf -- "$root"' EXIT
mkdir -p "$root/bin" "$root/project/build" "$root/home/Applications/Antigravity.app/Contents" "$root/home/Library/LaunchAgents"
export HOME="$root/home"
export PATH="$root/bin:$PATH"
cp -R scripts "$root/project/"
name='Antigravity Native ZH.app'
ditto "build/$name" "$root/project/build/$name"
cd "$root/project"
cat > "$root/bin/launchctl" <<'MOCK'
#!/bin/bash
set -eu
case "$1" in
  bootstrap) test -f "$3"; touch "$HOME/registered" ;;
  print) test -e "$HOME/registered" ;;
  bootout) rm "$HOME/registered" ;;
  *) exit 99 ;;
esac
MOCK
cat > build/Handoff <<'MOCK'
#!/bin/bash
[[ $1 == --diagnose ]] || exit 1
echo 'preflight true'
MOCK
chmod +x "$root/bin/launchctl" build/Handoff
[[ $(command -v launchctl) == "$root/bin/launchctl" ]]
cp "build/$name/Contents/Info.plist" "$HOME/Applications/Antigravity.app/Contents/"
# Keep the fallback fixture independent of whether this machine has the real app.
sed -i '' 's|^google=/Applications/Antigravity.app$|google="$HOME/Applications/Antigravity.app"|' scripts/handoff.sh
export LC_ALL=C
printf 'control\n' > "$HOME/Applications/unrelated"
bash scripts/install.sh
bash scripts/install.sh
test -f "$HOME/Applications/$name/Contents/Resources/runtime.json"
test ! -f "$HOME/registered"
other="$HOME/Library/LaunchAgents/fixture.plist"
plutil -create xml1 "$other"
plutil -insert WatchPaths -json '["/tmp/com.google.antigravity.ShipIt"]' "$other"
if bash scripts/handoff.sh enable; then echo 'Missed conflicting watcher' >&2; exit 1; fi
test ! -f "$HOME/registered"
mv "$other" "$root/other.plist"
bash scripts/handoff.sh enable
test -e "$HOME/registered"
plist="$HOME/Library/LaunchAgents/io.github.jchen0102.antigravity-native-zh.handoff.plist"
test "$(plutil -extract ProgramArguments.1 raw "$plist")" = '--after-update'
test "$(plutil -extract WatchPaths.0 raw "$plist")" = "$HOME/Library/Caches/com.google.antigravity.ShipIt/ShipIt_stderr.log"
if bash scripts/install.sh; then echo 'Replaced pinned launcher' >&2; exit 1; fi
bash scripts/uninstall.sh
test ! -f "$HOME/registered"
test ! -e "$HOME/Applications/$name"
test ! -e "$plist"
test -f "$HOME/Applications/Antigravity.app/Contents/Info.plist"
grep -q control "$HOME/Applications/unrelated"
echo 'PASS isolated install, update, conflict, handoff configuration and removal'
