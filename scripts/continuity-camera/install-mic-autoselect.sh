#!/bin/zsh
# Makes the iPhone (Continuity) microphone the default input when it appears (e.g. after plugging the cable).
# Event driven (no polling): it only wakes when the list of audio devices changes. Undo: ./uninstall-mic-autoselect.sh
set -e
H="$(cd "$(dirname "$0")" && pwd)"; D="$HOME/Library/Application Support/ContinuityFix/mic"; U=$(id -u)
mkdir -p "$D" "$HOME/Library/LaunchAgents"
clang -O1 -framework CoreAudio -framework CoreFoundation -o "$D/mic-autoselect" "$H/mic-autoselect.c"
cat > "$HOME/Library/LaunchAgents/com.local.micauto.plist" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>com.local.micauto</string>
<key>ProgramArguments</key><array><string>$D/mic-autoselect</string></array>
<key>RunAtLoad</key><true/><key>KeepAlive</key><true/>
</dict></plist>
PL
launchctl bootout gui/$U/com.local.micauto 2>/dev/null || true
launchctl bootstrap gui/$U "$HOME/Library/LaunchAgents/com.local.micauto.plist"
echo installed
