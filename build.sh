#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

universal=false
reuse_icon=false
for argument in "$@"; do
  case "$argument" in
    --universal) universal=true ;;
    --reuse-icon) reuse_icon=true ;;
    *) echo "Usage: ./build.sh [--universal] [--reuse-icon]" >&2; exit 2 ;;
  esac
done

# Metadata is checked before changing an existing build.
python3 scripts/release.py validate-version
app="${MUSICPLUG_APP_OUTPUT:-MusicPlug.app}"
cache="${TMPDIR:-/tmp}/MusicPlugCache"
mkdir -p .build "$app/Contents/MacOS" "$app/Contents/Resources"
work=$(mktemp -d "$PWD/.build/compile.XXXXXX")
trap 'rm -rf "$work"' EXIT

# --reuse-icon is an explicit local-build escape from recompiling an unchanged
# approved icon. Normal builds always use actool and never fall back silently.
if "$reuse_icon"; then
  test -s "$app/Contents/Resources/Assets.car"
  test -s "$app/Contents/Resources/MusicPlug.icns"
else
  DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}" \
    xcrun actool MusicPlug.icon --compile "$app/Contents/Resources" \
    --platform macosx --minimum-deployment-target 26.0 --app-icon MusicPlug \
    --output-partial-info-plist "$work/icon.plist" >/dev/null
fi

if "$universal"; then
  for architecture in arm64 x86_64; do
    swiftc -O -parse-as-library -module-cache-path "$cache" -target "$architecture-apple-macos26.0" \
      MusicPlug.swift ReleaseUpdates.swift -o "$work/MusicPlug-$architecture"
  done
  lipo -create "$work/MusicPlug-arm64" "$work/MusicPlug-x86_64" -output "$work/MusicPlug"
else
  architecture=$(uname -m)
  swiftc -O -parse-as-library -module-cache-path "$cache" -target "$architecture-apple-macos26.0" \
    MusicPlug.swift ReleaseUpdates.swift -o "$work/MusicPlug"
fi
python3 scripts/release.py write-info "$app/Contents/Info.plist"
cp "$work/MusicPlug" "$app/Contents/MacOS/MusicPlug"
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
echo "Built $app ($architecture; universal=$universal)"
