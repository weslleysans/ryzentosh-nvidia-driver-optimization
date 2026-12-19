#!/bin/zsh
# Installs the Continuity Camera fix for the current user. Nothing in the sealed system volume or the EFI is changed.
# Undo: ./uninstall.sh
set -e
H="$(cd "$(dirname "$0")" && pwd)"; D="$HOME/Library/Application Support/ContinuityFix"; U=$(id -u)
L=com.apple.cmio.ContinuityCaptureAgent; LA="$HOME/Library/LaunchAgents"
mkdir -p "$D" "$LA"
clang -dynamiclib -arch x86_64 -arch x86_64h -framework VideoToolbox -framework CoreMedia -framework CoreFoundation \
      -o "$D/continuity-fix.dylib" "$H/continuity-fix.c"
codesign -f -s - "$D/continuity-fix.dylib"
clang -fobjc-arc -framework AVFoundation -framework CoreMedia -framework Foundation -o "$D/holder" "$H/holder.m"
codesign -f -s - "$D/holder"
# Copy of Apple's agent plist (same launch triggers) plus DYLD_INSERT_LIBRARIES
python3 -I - "$D" <<'PY'
import plistlib, sys
D = sys.argv[1]
p = plistlib.load(open('/System/Library/LaunchAgents/com.apple.cmio.ContinuityCaptureAgent.plist', 'rb'))
p['EnvironmentVariables'] = {'DYLD_INSERT_LIBRARIES': D + '/continuity-fix.dylib'}
plistlib.dump(p, open(D + '/override.plist', 'wb'))
import os
la = os.path.expanduser('~/Library/LaunchAgents/')
plistlib.dump({'Label': 'com.local.continuityfix', 'RunAtLoad': True,
               'ProgramArguments': ['/bin/zsh', D + '/apply.sh']}, open(la + 'com.local.continuityfix.plist', 'wb'))
# The holder needs camera permission. Started directly by launchd, macOS silently denies it
# ("Policy disallows prompt"), so it is started inside a hidden Terminal, which gets the permission.
plistlib.dump({'Label': 'com.local.continuityholder', 'RunAtLoad': True,
               'ProgramArguments': ['/usr/bin/open', '-g', '-j', '-a', 'Terminal', D + '/run-holder.command']},
              open(la + 'com.local.continuityholder.plist', 'wb'))
PY
cat > "$D/apply.sh" <<APPLY
#!/bin/zsh
U=\$(id -u); L=$L
launchctl print gui/\$U/\$L 2>/dev/null | grep -q continuity-fix && exit 0
launchctl bootout gui/\$U/\$L 2>/dev/null; sleep 1
launchctl bootstrap gui/\$U "$D/override.plist"
APPLY
chmod +x "$D/apply.sh"
cat > "$D/run-holder.command" <<RUN
#!/bin/zsh
while true; do "$D/holder" >> /tmp/continuityholder.log 2>&1; sleep 3; done
RUN
chmod +x "$D/run-holder.command"
zsh "$D/apply.sh"
launchctl bootout gui/$U/com.local.continuityholder 2>/dev/null || true
launchctl bootstrap gui/$U "$LA/com.local.continuityholder.plist"
echo "If macOS asks for Camera access for Terminal, allow it."
echo "Installed. Connect the iPhone by cable (locked, landscape) and open FaceTime."
