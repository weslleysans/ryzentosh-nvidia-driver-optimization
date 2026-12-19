#!/bin/zsh
launchctl bootout gui/$(id -u)/com.local.micauto 2>/dev/null
rm -f "$HOME/Library/LaunchAgents/com.local.micauto.plist" "$HOME/Library/Application Support/ContinuityFix/mic/mic-autoselect"
echo removed
