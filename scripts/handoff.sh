#!/bin/bash
# Optional. Never run by the build, installer, CI or default launcher.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
[[ $(uname -s) == Darwin && $EUID -ne 0 ]] || exit 2
id=io.github.jchen0102.antigravity-native-zh
label="$id.handoff"
domain="gui/$(id -u)"
agents="$HOME/Library/LaunchAgents"
plist="$agents/$label.plist"
dir="$HOME/Library/Application Support/AntigravityNativeZH"
tool="$dir/Handoff"
app="$HOME/Applications/Antigravity Native ZH.app"
ship="$HOME/Library/Caches/com.google.antigravity.ShipIt"
google=/Applications/Antigravity.app
[[ -d "$google" ]] || google="$HOME/Applications/Antigravity.app"
[[ ! -L "$dir" && ! -L "$plist" && ! -L "$agents" ]] || exit 1
case "${1:-status}" in
status)
  if launchctl print "$domain/$label" >/dev/null 2>&1; then
    echo 'Enabled'
    "$tool" --diagnose
  else
    echo 'Disabled'
  fi
  ;;
disable)
  if launchctl print "$domain/$label" >/dev/null 2>&1; then launchctl bootout "$domain/$label"; fi
  if [[ -f "$plist" ]]; then
    [[ $(plutil -extract Label raw "$plist") == "$label" ]] || exit 1
    rm -- "$plist"
  fi
  rm -f -- "$tool" "$dir/launcher.cdhash" "$dir/last-version" "$dir/last-result.txt"
  rmdir "$dir" 2>/dev/null || true
  echo 'Disabled'
  ;;
enable)
  [[ ! -e "$plist" && ! -e "$dir" && ! -L "$app" ]] || { echo 'Existing setup detected. Disable it first.' >&2; exit 1; }
  for f in "$agents"/*.plist; do
    if [[ -f "$f" ]] && plutil -extract WatchPaths json -o - "$f" 2>/dev/null | grep -qF 'com.google.antigravity.ShipIt'; then
      echo 'Another update watcher exists. No changes made.' >&2
      exit 1
    fi
  done
  codesign --verify --deep --strict -R="identifier \"$id\"" "$app"
  pin=$(codesign -dv --verbose=4 "$app" 2>&1 | sed -n 's/^CDHash=//p')
  [[ "$pin" =~ ^[a-f0-9]{40}$ ]] || exit 1
  [[ -x build/Handoff ]] || { echo 'Build the launcher first.' >&2; exit 1; }
  mkdir -p "$agents" "$HOME/Library/Application Support"
  mkdir "$dir"
  trap 'rm -f -- "$plist" "$tool" "$dir/launcher.cdhash" "$dir/last-version"; rmdir "$dir" 2>/dev/null || true' EXIT
  install -m 700 build/Handoff "$tool"
  printf '%s\n' "$pin" > "$dir/launcher.cdhash"
  plutil -extract CFBundleShortVersionString raw "$google/Contents/Info.plist" > "$dir/last-version"
  "$tool" --diagnose | grep -q '^preflight true$'
  plutil -create xml1 "$plist"
  plutil -insert Label -string "$label" "$plist"
  plutil -insert LimitLoadToSessionType -string Aqua "$plist"
  plutil -insert ProgramArguments -array "$plist"
  plutil -insert ProgramArguments.0 -string "$tool" "$plist"
  plutil -insert ProgramArguments.1 -string --after-update "$plist"
  plutil -insert WatchPaths -array "$plist"
  plutil -insert WatchPaths.0 -string "$ship/ShipIt_stderr.log" "$plist"
  plutil -insert WatchPaths.1 -string "$ship" "$plist"
  plutil -insert ThrottleInterval -integer 3 "$plist"
  plutil -lint "$plist"
  launchctl bootstrap "$domain" "$plist"
  trap - EXIT
  echo 'Enabled'
  ;;
*) echo 'Usage: bash scripts/handoff.sh [status|enable|disable]' >&2; exit 2 ;;
esac
