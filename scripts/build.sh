#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname -s) == Darwin ]] || { echo 'macOS required' >&2; exit 1; }
[[ $# == 0 ]] || { echo 'Use scripts/install.sh for an explicit installation.' >&2; exit 2; }
[[ ! -L build ]] || exit 1
mkdir -p build
export MACOSX_DEPLOYMENT_TARGET=13.0
tmp=$(mktemp -d "$PWD/build/stage.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
app="$tmp/Antigravity Native ZH.app"
res="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$res/src" "$res/vendor/community" "$tmp/build/Chinese.iconset"
node -e 'if (+process.versions.node.split(".")[0] < 22) throw Error("Node.js 22+ required")'
for file in src/*.cjs vendor/community/*.js; do node --check "$file"; done
cp src/*.cjs src/profiles.json "$res/src/"
cp vendor/community/{LICENSE,*.json,translator.js} "$res/vendor/community/"
cp LICENSE "$res/"
node - "$res/runtime.json" <<'JS'
const fs = require("node:fs");
const path = fs.realpathSync(process.execPath);
const sha256 = require("node:crypto").createHash("sha256").update(fs.readFileSync(path)).digest("hex");
fs.writeFileSync(process.argv[2], JSON.stringify({path, sha256}));
JS
swiftc -module-cache-path "$PWD/build/SwiftCache" macos/Icon.swift -o "$tmp/Icon"
(cd "$tmp" && ./Icon && iconutil -c icns build/Chinese.iconset -o "$res/Chinese.icns")
swiftc -module-cache-path "$PWD/build/SwiftCache" -O macos/Integrity.swift macos/Launcher.swift -o "$app/Contents/MacOS/NativeZH"
version=$(node -p "require('./package.json').version")
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Antigravity Native ZH</string>
<key>CFBundleIdentifier</key><string>io.github.jchen0102.antigravity-native-zh</string>
<key>CFBundleExecutable</key><string>NativeZH</string>
<key>CFBundleIconFile</key><string>Chinese.icns</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
plutil -lint "$app/Contents/Info.plist"
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict --deep "$app"
dest="$PWD/build/Antigravity Native ZH.app"
if [[ -e "$dest" || -L "$dest" ]]; then
  [[ ! -L "$dest" && "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$dest/Contents/Info.plist")" == io.github.jchen0102.antigravity-native-zh ]] || exit 1
  mv "$dest" "$tmp/previous.app"
fi
mv "$app" "$dest" || { [[ ! -e "$tmp/previous.app" ]] || mv "$tmp/previous.app" "$dest"; exit 1; }
printf 'Built %s\n' "$dest"
swiftc -module-cache-path "$PWD/build/SwiftCache" -O macos/Integrity.swift macos/handoff/{Rules,main}.swift -o "$tmp/Handoff"
codesign --force --sign - --timestamp=none --identifier io.github.jchen0102.antigravity-native-zh.handoff "$tmp/Handoff"
mv -f "$tmp/Handoff" "$PWD/build/Handoff"
