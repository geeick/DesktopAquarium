#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
swift build -c release
BIN="$(swift build -c release --show-bin-path)"
APP="$PWD/dist/DesktopAquarium.app"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN/DesktopAquarium" "$APP/Contents/MacOS/DesktopAquarium"
cp packaging/Info.plist "$APP/Contents/Info.plist"
chmod +x "$APP/Contents/MacOS/DesktopAquarium"
codesign --force --sign - "$APP"
echo "Built $APP"
