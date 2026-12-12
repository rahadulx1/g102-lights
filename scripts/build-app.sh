#!/bin/bash
# Builds "G102 Lights.app" into ./build. Pass --install to copy it to ~/Applications.
set -euo pipefail
cd "$(dirname "$0")/.."

swift build -c release --product G102Lights
BIN="$(swift build -c release --show-bin-path)/G102Lights"
APP="build/G102 Lights.app"

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp "$BIN" "$APP/Contents/MacOS/G102Lights"
cp Resources/Info.plist "$APP/Contents/Info.plist"
codesign --force --deep --sign - "$APP"
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
    mkdir -p "$HOME/Applications"
    pkill -x G102Lights 2>/dev/null || true
    rm -rf "$HOME/Applications/G102 Lights.app"
    cp -R "$APP" "$HOME/Applications/"
    echo "Installed to ~/Applications/G102 Lights.app"
fi
