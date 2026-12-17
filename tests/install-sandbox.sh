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
cp Install.command "$root/project/"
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
# Run the real first-install path against fixtures. Replace both system calls
# in the disposable copy so no test can start an app or inspect a live session.
mkdir -p src tests
echo 'process.exit(process.env.BAD_CLIENT ? 1 : 0)' > src/doctor.cjs
echo 'require("node:test")("fixture", () => {})' > tests/mock.test.cjs
echo 'touch "$HOME/tested"' > scripts/test-macos.sh
echo 'test -f "$HOME/tested" && touch "$HOME/built"' > scripts/build.sh
cat > "$root/bin/fixture-session" <<'MOCK'
#!/bin/bash
exit "${SESSION_CODE:?}"
MOCK
cat > "$root/bin/fixture-open" <<'MOCK'
#!/bin/bash
[[ $1 == "$HOME/Applications/Antigravity Native ZH.app" && -d $1 ]] || exit 1
touch "$HOME/requested"
MOCK
chmod +x "$root/bin/fixture-session" "$root/bin/fixture-open"
sed -i '' -e 's|/usr/bin/open |fixture-open |g' -e 's|/usr/bin/pgrep |fixture-session |g' Install.command
grep -q '^fixture-open ' Install.command
grep -q '^if fixture-session ' Install.command
echo 'Checking the Finder and agent entry point'
if bash Install.command --invalid; then exit 1; fi
if BAD_CLIENT=1 bash Install.command; then exit 1; fi
bash Install.command --check | grep -Fx 'RESULT=ready'
test ! -e "$HOME/tested" && test ! -e "$HOME/built" && test ! -e "$HOME/Applications/$name" || exit 1
for code in 0 2 1; do
  if [[ $code == 1 ]]; then
    SESSION_CODE=$code bash Install.command | grep -Fx 'RESULT=launch-requested'
    test -e "$HOME/requested"
    rm "$HOME/requested"
  else
    SESSION_CODE=$code bash Install.command | grep -Fx 'RESULT=deferred'
    test ! -e "$HOME/requested"
  fi
  test ! -e "$HOME/registered"
  test -f "$HOME/built"
  mv "$HOME/Applications/$name" "$root/old-$code.app"
done
bash Install.command --install-only | grep -Fx 'RESULT=installed'
test ! -e "$HOME/requested"
if bash Install.command --install-only; then echo 'Overwrote previous install' >&2; exit 1; fi
if bash scripts/install.sh --first-install; then exit 1; fi
echo 'PASS preflight, first installation, busy and unknown sessions, launch, no overwrite'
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
