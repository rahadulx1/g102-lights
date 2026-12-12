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
# Use the stable local identity (scripts/setup-signing.sh) so macOS keeps permissions across rebuilds;
# fall back to ad-hoc signing, which makes macOS treat every build as a new app.
IDENTITY="G102 Lights Local Signing"
if security find-certificate -c "$IDENTITY" >/dev/null 2>&1; then
    codesign --force --deep --sign "$IDENTITY" "$APP"
else
    echo "warning: \"$IDENTITY\" not found; signing ad hoc (run scripts/setup-signing.sh to keep permissions across rebuilds)"
    codesign --force --deep --sign - "$APP"
fi
echo "Built $APP"

if [[ "${1:-}" == "--install" ]]; then
    mkdir -p "$HOME/Applications"
    pkill -x G102Lights 2>/dev/null || true
    rm -rf "$HOME/Applications/G102 Lights.app"
    cp -R "$APP" "$HOME/Applications/"
    echo "Installed to ~/Applications/G102 Lights.app"
fi
