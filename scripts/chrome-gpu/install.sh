#!/bin/bash
# Creates ~/Applications/"Chrome (GPU fixa).app": opens the normal Google Chrome with --disable-gpu-process-crash-limit,
# so Chrome never gives up on the GPU (software rendering, ~16 fps) after a few GPU-process crashes.
# Nothing inside /Applications/Google Chrome.app or the system is changed. Undo: ./uninstall.sh
set -e
CHROME="/Applications/Google Chrome.app"
[ -d "$CHROME" ] || { echo "Google Chrome not found in /Applications"; exit 1; }
APP="$HOME/Applications/Chrome (GPU fixa).app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$HOME/Applications"
cp "$CHROME/Contents/Resources/app.icns" "$APP/Contents/Resources/app.icns"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleName</key><string>Chrome (GPU fixa)</string>
<key>CFBundleDisplayName</key><string>Chrome (GPU fixa)</string>
<key>CFBundleIdentifier</key><string>com.local.chrome-gpu-fixa</string>
<key>CFBundleExecutable</key><string>open-chrome</string>
<key>CFBundleIconFile</key><string>app</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
cat > "$APP/Contents/MacOS/open-chrome" <<'SH'
#!/bin/bash
exec "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --disable-gpu-process-crash-limit "$@"
SH
chmod +x "$APP/Contents/MacOS/open-chrome"
xattr -cr "$APP"; codesign -s - -f --deep "$APP" 2>/dev/null || true
echo "Created: $APP"
echo "Quit Chrome completely (Cmd+Q), open it from this app, and replace the Dock icon with it."
echo "Check: ps -Ao command | grep 'type=gpu-process' | grep -v grep   (must NOT contain --use-gl=disabled)"
