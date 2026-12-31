#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
APP="$PWD/build/月历.app"
VERSION="${1:-1.0.0}"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp YearData.plist LICENSE docs/holiday-cn-LICENSE docs/HKO-NOTICE.txt "$APP/Contents/Resources/"
for arch in arm64 x86_64; do
  swiftc -swift-version 6 -target "$arch-apple-macos13.0" -O \
    YearData.swift main.swift -o "build/MenuCalendar-$arch"
done
lipo -create build/MenuCalendar-arm64 build/MenuCalendar-x86_64 -output "$APP/Contents/MacOS/MenuCalendar"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>MenuCalendar</string>
<key>CFBundleIdentifier</key><string>com.norcy.menu-calendar</string>
<key>CFBundleName</key><string>月历</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0.0</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
plutil -replace CFBundleShortVersionString -string "$VERSION" "$APP/Contents/Info.plist"
plutil -insert CFBundleVersion -string "$VERSION" "$APP/Contents/Info.plist"
codesign --force --sign "${YUELI_SIGN_IDENTITY:-Apple Development}" "$APP"
printf '%s\n' "$APP"
