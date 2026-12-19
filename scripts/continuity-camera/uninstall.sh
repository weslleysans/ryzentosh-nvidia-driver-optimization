#!/bin/zsh
U=$(id -u); L=com.apple.cmio.ContinuityCaptureAgent
launchctl bootout gui/$U/com.local.continuityholder 2>/dev/null
launchctl bootout gui/$U/com.local.continuityfix 2>/dev/null
pkill -f run-holder.command; pkill -f ContinuityFix/holder
rm -f ~/Library/LaunchAgents/com.local.continuityholder.plist ~/Library/LaunchAgents/com.local.continuityfix.plist
launchctl bootout gui/$U/$L 2>/dev/null; sleep 1
launchctl bootstrap gui/$U /System/Library/LaunchAgents/$L.plist && echo "Original Apple service restored."
rm -rf "$HOME/Library/Application Support/ContinuityFix"
