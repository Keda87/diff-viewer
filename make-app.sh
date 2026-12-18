#!/bin/sh
set -e
cd "$(dirname "$0")"
swift build -c release
APP="DiffViewer.app"
rm -rf "$APP" && mkdir -p "$APP/Contents/MacOS"
cp .build/release/DiffViewer "$APP/Contents/MacOS/"
cat > "$APP/Contents/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Diff Viewer</string>
<key>CFBundleDisplayName</key><string>Diff Viewer</string>
<key>CFBundleExecutable</key><string>DiffViewer</string>
<key>CFBundleIdentifier</key><string>local.diffviewer</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
# codesign is sporadically SIGKILLed right after the copy; retry, then verify
for _ in 1 2 3; do codesign --force -s - "$APP" 2>/dev/null && break; done
codesign -v "$APP"
echo "Built $APP"
