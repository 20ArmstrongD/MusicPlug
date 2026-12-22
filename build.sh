#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=MusicPlug.app
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
# Compile the layered Icon Composer icon (light, dark, clear, tinted) into
# Assets.car, plus a flat MusicPlug.icns fallback. actool ships with Xcode.
DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}" \
  xcrun actool MusicPlug.icon --compile "$app/Contents/Resources" \
  --platform macosx --minimum-deployment-target 26.0 --app-icon MusicPlug \
  --output-partial-info-plist "$TMPDIR/MusicPlug-icon.plist" >/dev/null
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.donnie.MusicPlug</string>
<key>CFBundleExecutable</key><string>MusicPlug</string>
<key>CFBundleName</key><string>MusicPlug</string>
<key>CFBundleIconFile</key><string>MusicPlug</string>
<key>CFBundleIconName</key><string>MusicPlug</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
<key>NSAppleEventsUsageDescription</key><string>MusicPlug reads artwork and track details and controls playback in Music.</string>
</dict></plist>
PLIST
swiftc -module-cache-path "$TMPDIR/MusicPlugCache" MusicPlug.swift -o "$app/Contents/MacOS/MusicPlug"
codesign --force --sign - "$app"
codesign --verify "$app"
