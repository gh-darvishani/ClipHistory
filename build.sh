#!/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

# Build into a staging bundle, then install over /Applications/ClipHistory.app.
APP="build/ClipHistory.app"
DEST="/Applications/ClipHistory.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>              <string>ClipHistory</string>
    <key>CFBundleDisplayName</key>       <string>ClipHistory</string>
    <key>CFBundleIdentifier</key>        <string>dev.webhead.cliphistory</string>
    <key>CFBundleExecutable</key>        <string>ClipHistory</string>
    <key>CFBundleVersion</key>           <string>1.0</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundlePackageType</key>       <string>APPL</string>
    <key>LSMinimumSystemVersion</key>    <string>13.0</string>
    <key>LSUIElement</key>               <true/>
    <key>NSPrincipalClass</key>          <string>NSApplication</string>
    <key>NSHighResolutionCapable</key>   <true/>
</dict>
</plist>
PLIST

swiftc -O \
    -target arm64-apple-macos13.0 \
    -framework Cocoa -framework Carbon \
    -o "$APP/Contents/MacOS/ClipHistory" \
    Sources/main.swift

# Stable ad-hoc signature so the Accessibility grant sticks across rebuilds.
codesign --force --sign - --identifier dev.webhead.cliphistory "$APP"

# Install, then let launchd bring the new build back up (if an agent is installed).
AGENT="$HOME/Library/LaunchAgents/dev.webhead.cliphistory.plist"

if [ -f "$AGENT" ]; then
    launchctl bootout "gui/$(id -u)/dev.webhead.cliphistory" 2>/dev/null || true
    sleep 1
else
    pkill -f "ClipHistory.app/Contents/MacOS/ClipHistory" 2>/dev/null || true
fi

rm -rf "$DEST"
ditto "$APP" "$DEST"

if [ -f "$AGENT" ]; then
    launchctl bootstrap "gui/$(id -u)" "$AGENT"
else
    open "$DEST"
fi

echo "Installed: $DEST"
