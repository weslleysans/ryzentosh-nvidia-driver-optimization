# Ryzentosh + NullMoth NVIDIA driver on macOS Tahoe 26: Optimization & Fixes Guide

**English** | [Português (Brasil)](README.pt-BR.md)

Real-world fixes and measured optimizations for a Hackintosh with an **AMD Ryzen CPU** and an **NVIDIA RTX GPU**
on **macOS Tahoe 26**, using the community **NullMoth NVIDIA driver**.

> **Not affiliated with NullMoth.** This guide uses the open-source driver by NullMoth
> ([nullmoth/nvidia-macos-driver](https://github.com/nullmoth/nvidia-macos-driver)). All credit for the driver goes to its authors.
> This repository only documents configuration changes, workarounds and measurements made on one machine.
> It does not redistribute the driver.

## Tested on
| Part | Value |
|---|---|
| macOS | Tahoe 26.7.4 |
| Driver | NullMoth NVIDIA driver 3.4.1 (NVMTL Metal plugin over NVK/Mesa Vulkan) |
| CPU | AMD Ryzen 5 3600 |
| Board | ASUS TUF B550M-PLUS |
| GPU | NVIDIA RTX 3070 |
| RAM | 4x8 GB DDR4 (DOCP 3200 MHz) |
| Boot | OpenCore |
| Display | 1080p @ 144 Hz |


## How to use this guide
Tested on: macOS Tahoe 26.7.4, NullMoth driver 3.4.1, RTX 3070, Ryzen 5 3600, OpenCore.
Every item has: symptom, cause, fix, **how to undo**, and measured result.
Do ONE item at a time, reboot when the item says so, and test before moving on.
Every `sudo` command below can be pasted into Terminal. Back up before changing anything (backups are already in the commands).
Safety rules:
- Never erase or format your Windows drive.
- If the Mac does not boot after an item: in the OpenCore menu (NullMoth "1401" USB stick) choose
  "Start once without NVIDIA driver", then apply the item's "How to undo".
- A driver update through the 1401 app overwrites items 2, 3 and 6. Reapply them afterwards.

## Contents
1. [Network: Wi-Fi and Bluetooth (Intel AX200), Handoff and Continuity](#1-network-wi-fi-and-bluetooth-intel-ax200-handoff-and-continuity)
2. [Chrome stutters: turn on hardware acceleration](#2-chrome-stutters-turn-on-hardware-acceleration)
3. [Faster app launch (Vulkan dylib without 2,964 useless binds)](#3-faster-app-launch-vulkan-dylib-without-2964-useless-binds)
4. [No screen saver (avoids a broken lock screen)](#4-no-screen-saver-avoids-a-broken-lock-screen)
5. [Surface import cache (less CPU when switching desktops)](#5-surface-import-cache-less-cpu-when-switching-desktops)
6. [App icons missing in Spotlight search (build the driver plugin)](#6-app-icons-missing-in-spotlight-search-build-the-driver-plugin)
7. [General notes](#7-general-notes)
8. [Lock screen flickering/hanging (SIGFPE in loginwindow, VFX/AvatarKit)](#8-lock-screen-flickeringhanging-sigfpe-in-loginwindow-vfxavatarkit)
9. [Desktop (Space) switching freezing the mouse for ~100-300 ms](#9-desktop-space-switching-freezing-the-mouse-for-100-300-ms)
10. [Screen recording with OBS slowing the system](#10-screen-recording-with-obs-slowing-the-system)
11. [Quick Look (space bar) on heavy video, laggy mouse](#11-quick-look-space-bar-on-heavy-video-laggy-mouse)
12. [Chrome: heavy WebGL pages](#12-chrome-heavy-webgl-pages)
13. [Boot hanging at `NVRM-xnu: bar1: placing BAR1` (THE BIGGEST PROBLEM; fixed by blocking the Windows NVMe drive in macOS)](#13-boot-hanging-at-nvrm-xnu-bar1-placing-bar1-the-biggest-problem-fixed-by-blocking-the-windows-nvme-drive-in-macos)
14. [DOCP/XMP in the BIOS (RAM from 2400 to 3200 MHz)](#14-docpxmp-in-the-bios-ram-from-2400-to-3200-mhz)
15. [Stop `mediaanalysisd` (photo analysis hammering disk and CPU)](#15-stop-mediaanalysisd-photo-analysis-hammering-disk-and-cpu)
16. [OBS: turn off the preview](#16-obs-turn-off-the-preview)
17. [OpenCore menu timeout (5 -> 10 s)](#17-opencore-menu-timeout-5---10-s)
18. [TRIM on a SATA SSD (applied and verified: TRIM Support = Yes)](#18-trim-on-a-sata-ssd-applied-and-verified-trim-support--yes)
19. [Tested and DISCARDED (to save you time)](#19-tested-and-discarded-to-save-you-time)
20. [Chrome on heavy WebGL sites (e.g. landonorris.com)](#20-chrome-on-heavy-webgl-sites-eg-landonorriscom)
21. [Mission Control, desktop switching and windows with high CPU (WindowServer)](#21-mission-control-desktop-switching-and-windows-with-high-cpu-windowserver)
22. [Known issues: what we tested, what we tried, and what is still unsolved](#22-known-issues-what-we-tested-what-we-tried-and-what-is-still-unsolved)

---

## 1. Network: Wi-Fi and Bluetooth (Intel AX200), Handoff and Continuity
**Hardware:** ASUS TUF B550M-PLUS (WI-FI): Intel AX200 (Wi-Fi 6 + Bluetooth) and Realtek 2.5GbE. The cable (Realtek, `RTL812xLucy.kext`) works from the start. **Wi-Fi does NOT work with the default method.** Here is everything we tried.

| What we tried | Result |
|---|---|
| `itlwm.kext` 2.3.0 (the one shipped in the NullMoth 1401 EFI) | **Kernel panic in the network stack** (`soreceive`). Kept disabled (`Enabled = false`). |
| `itlwm` 2.3.0 rebuilt with the double-free fix (PR #1078 of OpenIntelWireless/itlwm) + the HeliPort app | **The Mac stopped booting** (stuck right after the `placing BAR1` line). Reverted. Later we saw the same panic type in boots before this attempt, so it may not have been the only cause, but do not repeat it. |
| **AirportItlwm 2.4.0-alpha** (`laobamac/itlwm`, release `v2.4.0-alpha`) + boot-arg `itlwm_he=1`, `itlwm.kext` disabled | **WORKED.** The first try was rolled back during a period of unrelated boot panics (item 13 and the overclock); the second try worked and stayed. |
| ForbiddenItlwm 0.8.0-alpha.1 (`retropineaple/ForbiddenItlwm`) + BTLEAdvFixup 0.9.14 + `-btleadv` | Prepared and **undone before the first boot**: its only gain was AirDrop, and it changes the Bluetooth stack (open issues about headphones, BLE mouse and bluetoothd). Decision: stay with AirportItlwm. |

**What works (AirportItlwm):**
1. Download the AirportItlwm release for Tahoe from the project's releases page and check its SHA-256 against the one published there.
2. Copy `AirportItlwm.kext` to `EFI/OC/Kexts/`.
3. In `config.plist`: `Kernel > Add`, add `AirportItlwm.kext` with `Enabled = true` and `MinKernel = 25.0.0` (Tahoe only). Keep `itlwm.kext` at `Enabled = false`. **Never enable both.**
4. Add the boot-arg `itlwm_he=1` (turns on Wi-Fi 6).
5. Back up the EFI folder and `config.plist` first, and reboot.
**How to undo:** restore the `config.plist` backup (or set `AirportItlwm.kext` to `Enabled = false` and remove `itlwm_he=1`).
**Result:** 802.11ax, 5 GHz, 160 MHz, link rate ~490 Mbps, download ~420 Mbps, upload ~180 Mbps, ping ~2.5 ms, country BR. Note: `networksetup -getairportnetwork` prints "not associated" even when connected (a read-out bug of this driver). The network order stays Ethernet first, Wi-Fi second.
**Rules:** never load `itlwm.kext` together with AirportItlwm/ForbiddenItlwm. Turn off `IntelBTPatcher` when using BTLEAdvFixup (Lilu panics with two plugins on the same hook). Before a macOS update, boot once without `-btleadv`/BTLEAdvFixup. `laobamac/itlwm` was archived later; ForbiddenItlwm is the active fork.

**Bluetooth (AX200):** works with the Intel Bluetooth kexts that ship in the 1401 EFI (`IntelBluetoothFirmware`, `BlueToolFixup`, `IntelBTPatcher`). Audio works.

**Handoff and Continuity (with an iPhone):**
- **Works:** Handoff and Continuity. They need the **iPhone's Bluetooth turned ON**. When it was off, Continuity looked broken; turning it on fixed it.
- **Does NOT work:** AirDrop (AWDL is not implemented by AirportItlwm; ForbiddenItlwm reports it, we did not adopt it), Instant Hotspot, Continuity Camera, and **iPhone Mirroring** (see 22.8).

## 2. Chrome stutters: turn on hardware acceleration
**Symptom:** scrolling and tabs stutter; WebGL "not supported".
**Cause:** Chrome had `hardware_acceleration_mode.enabled=false` (CPU rendering).
**Fix** (quit Chrome completely first, Cmd+Q):
```bash
cp "$HOME/Library/Application Support/Google/Chrome/Local State" "$HOME/Library/Application Support/Google/Chrome/Local State.before-hwaccel"
python3 - <<'PY'
import json,os
p=os.path.expanduser('~/Library/Application Support/Google/Chrome/Local State')
d=json.load(open(p)); d.setdefault('hardware_acceleration_mode',{})['enabled']=True
d['hardware_acceleration_mode_previous']=True
json.dump(d,open(p,'w'))
PY
```
(Or: Chrome > Settings > System > "Use graphics acceleration when available".)
**How to undo:** quit Chrome and `cp ".../Local State.before-hwaccel" ".../Local State"`.
**Result:** plain page scrolling at ~140 fps (median 6.9 ms); WebGL2 and WebGPU work.

## 3. Faster app launch (Vulkan dylib without 2,964 useless binds)
**Symptom:** every app that uses Metal takes ~0.5 s longer to open.
**Cause:** `libvulkan_nouveau.dylib` has 3,014 binds, 2,964 of which are weak "flat namespace" symbols that exist nowhere. dyld searches every loaded library for each one.
**Fix:** use `scripts/unflat.py` (in this repository). It removes only those binds and re-signs.
```bash
D=/Library/GPUBundles/nvmtl
sudo cp -p $D/libvulkan_nouveau.dylib $D/libvulkan_nouveau.dylib.before-unflat
python3 scripts/unflat.py $D/libvulkan_nouveau.dylib.before-unflat /tmp/libvulkan_nouveau.dylib   # usage: unflat.py input output
xattr -cr /tmp/libvulkan_nouveau.dylib && codesign --force -s - /tmp/libvulkan_nouveau.dylib
sudo cp /tmp/libvulkan_nouveau.dylib $D/libvulkan_nouveau.dylib
```
Reboot. **How to undo:**
```bash
sudo mv /Library/GPUBundles/nvmtl/libvulkan_nouveau.dylib.before-unflat /Library/GPUBundles/nvmtl/libvulkan_nouveau.dylib
```
and reboot. **Result:** dlopen 205 -> 6 ms; Calculator 750 -> 330-470 ms; Safari (Metal init) 518 -> 29 ms.

## 4. No screen saver (avoids a broken lock screen)
**Symptom:** after sitting idle, the lock screen flickers and does not accept input; only a reboot helps.
**Cause:** the screen saver starts at 20 min (default) and opens the lock screen, which draws the user picture with VFX. The driver rejects a data format of that kernel, VFX divides by zero and `SecurityAgent`/`loginwindow` crash (NullMoth issues #569 #624 #705, no published fix).
**Workaround:**
```bash
defaults -currentHost write com.apple.screensaver idleTime -int 0
defaults write com.apple.screensaver askForPassword -int 0
defaults write com.apple.screensaver askForPasswordDelay -int 0
sudo pmset -a sleep 0 displaysleep 0 disksleep 0 powernap 0 standby 0 autopoweroff 0
```
**How to undo:**
```bash
defaults -currentHost delete com.apple.screensaver idleTime
sudo pmset -a sleep 10 displaysleep 10 disksleep 10 powernap 1 standby 1 autopoweroff 1
```
(See item 8 for the real fix. Until you apply it, do not lock the screen manually or via hot corner.)

## 5. Surface import cache (less CPU when switching desktops)
**Symptom:** switching desktops/Mission Control still burns CPU creating textures every frame.
**Cause:** WindowServer imports the same surface many times. The `NVMTL_SURF_IMPORT_CACHE` switch (off by default; the author asks you to check screenshots work first) caches the imports.
**Fix** (reboot afterwards; do item 21 first so the "my settings" block exists):
```bash
sudo cp /Library/GPUBundles/nvmtl/nvrm610.conf /Library/GPUBundles/nvmtl/nvrm610.conf.before-importcache
sudo python3 - <<'PY'
p='/Library/GPUBundles/nvmtl/nvrm610.conf'
s=open(p).read()
if 'NVMTL_SURF_IMPORT_CACHE' not in s:
    s=s.replace('# --- end my settings ---','NVMTL_SURF_IMPORT_CACHE=1\n# --- end my settings ---')
open(p,'w').write(s)
PY
```
**How to undo:** `sudo cp /Library/GPUBundles/nvmtl/nvrm610.conf.before-importcache /Library/GPUBundles/nvmtl/nvrm610.conf` and reboot.
**Result (7 s of desktop switching):** texture creation 394 -> 14 ms; memory allocation 427 -> 9 ms; kernel calls 707 -> 41 ms.
**Safety checks:** screenshots (Cmd+Shift+3) work with the cache on. If screen capture fails on your Mac, undo this item.

## 6. App icons missing in Spotlight search (build the driver plugin)
**Symptom:** in Spotlight (Cmd+Space) application rows show no icon.
**Cause (NullMoth issues #676 and #756):** macOS hands over icons as an RGBA16Float texture with several mip levels. The driver copied only the largest level; Spotlight draws small and reads empty (transparent) levels. Clearing the icon cache and rebuilding LaunchServices does **not** help.
**Fix:** the fix is in the driver source code (closed on 2026-12-18) but **not** in release 3.4.1. Until the next release, build the plugin yourself (needs Xcode):
```bash
# 1) public Vulkan headers (text only)
mkdir -p ~/nvmtl-build && cd ~/nvmtl-build
git clone --depth 1 --branch v1.4.309 https://github.com/KhronosGroup/Vulkan-Headers.git
# 2) driver source (github.com/nullmoth/nvidia-macos-driver), plugin/ folder
cd <repository folder>/plugin
xcrun clang -arch x86_64 -mmacosx-version-min=15.0 -bundle -fobjc-arc -O1 -DNVMTL_RELEASE=1 \
  -Wno-protocol -Wno-incomplete-implementation -Werror=unguarded-availability-new \
  -I$HOME/nvmtl-build/Vulkan-Headers/include -o /tmp/NVMTLDriver \
  NVMTLDevice.m nvmtl_dlss.c dlss/elfhost.c dlss/lnxlibc.c \
  -framework Foundation -framework Metal -framework IOSurface -framework IOKit -framework CoreFoundation -framework MetalFX -liconv
# 3) check BEFORE installing: same libraries and same symbols as the installed one
B=/Library/GPUBundles/NVMTLDriver.bundle/Contents/MacOS/NVMTLDriver
diff <(otool -L $B | tail -n +2 | awk '{print $1}') <(otool -L /tmp/NVMTLDriver | tail -n +2 | awk '{print $1}') && echo same libraries
diff <(nm -gU $B | awk '{print $3}' | sort) <(nm -gU /tmp/NVMTLDriver | awk '{print $3}' | sort) && echo same symbols
vtool -show-build /tmp/NVMTLDriver | grep minos     # must be 15.0
strings -a /tmp/NVMTLDriver | grep NVMTL_FLAVOR      # must be release
# 4) BACKUP and install
mkdir -p ~/driver-backups
sudo cp -p $B ~/driver-backups/NVMTLDriver.original
sudo cp -Rp /Library/GPUBundles/NVMTLDriver.bundle/Contents/_CodeSignature ~/driver-backups/_CodeSignature.original
sudo cp /tmp/NVMTLDriver $B && sudo chmod 755 $B && sudo chown root:wheel $B
sudo codesign -f -s - /Library/GPUBundles/NVMTLDriver.bundle
sudo codesign --verify --deep --strict /Library/GPUBundles/NVMTLDriver.bundle && echo signature OK
```
Reboot through OpenCore.
**How to undo** (from macOS; if the Mac does not boot, first use "Start once without NVIDIA driver" in 1401):
```bash
B=/Library/GPUBundles/NVMTLDriver.bundle
sudo cp ~/driver-backups/NVMTLDriver.original $B/Contents/MacOS/NVMTLDriver
sudo rm -rf $B/Contents/_CodeSignature && sudo cp -Rp ~/driver-backups/_CodeSignature.original $B/Contents/_CodeSignature
```
and reboot. **Result:** app icons came back in Spotlight (confirmed).
**Note:** once a release with the fix is out (3.4.2 or later), install it through the 1401 app instead of building.

## 7. General notes
- A `NVMTL_*` key in `nvrm610.conf` only takes effect after a reboot (WindowServer reads it at start). App-only keys can be tested by launching the app with `NVMTL_PROCESS_ENV=1 NVMTL_KEY=value /path/to/app`.
- Tested and **not** recommended: `NVRM_EVENT_WAIT` for Chrome (no measured gain), the driver's VRR.
- Measurement script: `scripts/gestos.py` (WindowServer CPU during Mission Control, Spotlight, Launchpad, F11 and desktop switching).
- To report a problem to NullMoth, use "Send logs" in the 1401 app and paste the ID into the issue. Never publish serial numbers, MAC addresses, IPs, e-mails or keys.

## 8. Lock screen flickering/hanging (SIGFPE in loginwindow, VFX/AvatarKit)
**Symptom:** after being idle (or on lock), the lock screen flickers and will not let you in.
**Cause:** the account has a Memoji (`AvatarRepresentation` attribute). AVTView draws it with a compute kernel the driver rejects, the pipeline stays nil and loginwindow dies with a division by zero.
**Fix:**
```bash
U=$(whoami)
sudo dscl . -read /Users/$U dsAttrTypeNative:AvatarRepresentation | tail -n +2 | tr -d ' \n' | xxd -r -p > ~/AvatarRepresentation.before.bin   # backup
sudo dscl . -delete /Users/$U dsAttrTypeNative:AvatarRepresentation
```
**How to undo:** System Settings > Users & Groups > picture > Memoji > create it again.
**Test:** Ctrl+Cmd+Q and unlock. Result: lock and unlock became fast.

## 9. Desktop (Space) switching freezing the mouse for ~100-300 ms
**Symptom:** when switching desktops (Dock, gesture, top of Mission Control) with apps open, the animation and mouse stop for a moment.
**Cause:** the NVAccel kext holds the "accelerator lock" while waiting for the GPU to finish writing a surface (up to 100 ms). Importing new surfaces (nvRmApiSurfShare) on WindowServer's main thread queues behind that lock. Measured: small surfaces taking exactly ~100 ms each; `sysctl debug.nvaccel_surface_gpu_timeouts` shows the timeouts.
**Fix (the author left it ready, switched off):**
```bash
sudo sysctl debug.nvaccel_pageoff_unlocked_wait=1      # takes effect immediately
```
To enable it on every boot, create `/usr/local/bin/nvaccel-unlocked.sh` (waits for the sysctl to exist, then runs `sysctl -w debug.nvaccel_pageoff_unlocked_wait=1`) and a LaunchDaemon `local.nvaccel-unlocked` with RunAtLoad.
**How to undo:**
```bash
sudo sysctl debug.nvaccel_pageoff_unlocked_wait=0
sudo launchctl bootout system /Library/LaunchDaemons/local.nvaccel-unlocked.plist
sudo rm /Library/LaunchDaemons/local.nvaccel-unlocked.plist /usr/local/bin/nvaccel-unlocked.sh
```
**Result (RTX 3070):** import ~200 ms -> ~28 ms total, no timeouts; no panic. Note: the author marked it as untested on cards; test on your own system.

## 10. Screen recording with OBS slowing the system
**Cause:** OBS uses the x264 encoder (CPU). **Fix:** OBS > Settings > Output > Advanced mode > Recording > Encoder "Dynamically Registered avc1 Video Encoder" (the driver's NVENC H.264). OBS CPU ~110% -> ~66%. **How to undo:** go back to x264 / Simple mode. Tip: full-screen capture already costs ~35% of WindowServer; close OBS when watching video.

## 11. Quick Look (space bar) on heavy video, laggy mouse
**Cause:** Live Text analyzes every video frame (process `mediaanalysisd`) on the CPU, because a Hackintosh has no Neural Engine (~70% CPU, peak 100%). **Fix:** System Settings > General > Language & Region > turn off "Live Text". **How to undo:** turn it back on.

## 12. Chrome: heavy WebGL pages
If Chrome shows "Context Lost" and the page goes blank: check that hardware acceleration is on (Chrome > Settings > System). Some sites (e.g. igloo.inc) crash the GPU through a driver bug (`channel FAULTED ... FAULT_PDE addr 0x0` in ANGLE's `fixIndexBuffer` kernel); no `nvrm610.conf` switch fixes it, only a driver fix. Do NOT use `NVMTL_NO_BINDLESS=1`: Chrome itself stops drawing.

## 13. Boot hanging at `NVRM-xnu: bar1: placing BAR1` (THE BIGGEST PROBLEM; fixed by blocking the Windows NVMe drive in macOS)
**Symptom:** only ~30% of boots reached the desktop. The rest stopped at random points, most often at `placing BAR1 8192 MB` (frozen screen; the Caps Lock LED lights up and goes off, meaning the system is outside macOS). It was not a missing Resizable BAR (that was already right: VBIOS updated, Above 4G and Re-Size BAR on).
**Cause (strong hypothesis, not fully isolated):** macOS reading the Windows NVMe drive during boot. It was not overclocking or memory: the hang continued with DOCP off and, after the block below, never appeared again, even with DOCP ON (RAM 3200 MHz).
**Fix** (OpenCore, on the USB stick; back up `config.plist` first):
1. `Kernel > Block`: add `com.apple.iokit.IONVMeFamily` with `Strategy = Exclude`, `Enabled = true`.
2. `Kernel > Add`: disable (`Enabled = false`) `NVMeFix.kext`.
3. BIOS (helps, how much was not isolated): Global C-state = Disabled; Power Supply Idle Control = Typical Current Idle.
**Consequence:** the Windows drive no longer shows up in macOS (Windows is not affected). That is the price.
**How to undo:** restore the `config.plist` backup (or remove the Block and re-enable `NVMeFix.kext`). The BAR1 hang tends to come back.
**Result:** from ~30% good boots to 4-5 good boots in a row, and stable since.
**Did not work (do not repeat):** `ResizeAppleGpuBars = -1` (worse: hangs earlier, at `PCI configuration begin`); boot-arg `-nvrmsmallbar`; NVRAM reset.
**Not isolated:** which of the 3 changes gave the gain, and whether the cause is Windows Fast Startup, the SSD firmware or NVMeFix. If you test, turn off Windows Fast Startup and change ONE thing at a time.

## 14. DOCP/XMP in the BIOS (RAM from 2400 to 3200 MHz)
**Symptom:** RAM running below what the kit supports. **Fix:** BIOS > enable DOCP (3200 profile). **Measured result (4 DIMMs, Ryzen 5 3600):** 1-thread read 12.3 -> 25.7 GB/s; total ~25 -> ~39 GB/s. No panic and no BAR1 hang. **How to undo:** disable DOCP or "Load Optimized Defaults" (then re-check Above 4G, Resizable BAR, CSM off). If the BIOS gives no video: Clear CMOS. Before DOCP, a ~4 s panic in logd had been blamed on overclocked memory; it did not come back.

## 15. Stop `mediaanalysisd` (photo analysis hammering disk and CPU)
**Symptom:** "slow" SSD, ~6000 transfers/s with the Photos app open. **Fix:** `launchctl disable gui/$(id -u)/com.apple.mediaanalysisd`, then `launchctl bootout gui/$(id -u)/com.apple.mediaanalysisd` (or log out and in). **How to undo:** `launchctl enable gui/$(id -u)/com.apple.mediaanalysisd`. **Effect:** no automatic photo/video analysis (Live Text in images, content search in Photos).

## 16. OBS: turn off the preview
**Symptom:** an idle OBS used ~50% of WindowServer. **Fix:** with OBS closed, set `PreviewEnabled=false` in `~/Library/Application Support/obs-studio/user.ini` (copy it first). **Result:** WindowServer ~50% -> ~31%. **How to undo:** set it back to `true`.

## 17. OpenCore menu timeout (5 -> 10 s)
`Misc > Boot > Timeout = 10`, to leave time to pick an entry. **How to undo:** set it back to 5 (or restore the `config.plist` backup).

## 18. TRIM on a SATA SSD (applied and verified: TRIM Support = Yes)
macOS shows "TRIM Support: No" on SSDs it does not recognize. `sudo trimforce enable` turns TRIM on and **reboots the Mac by itself**. Gain: the SSD keeps its write speed over time. Small risk: bad firmware on cheap SSDs can misbehave; look up reports for your model first. **How to undo:** `sudo trimforce disable`.

## 19. Tested and DISCARDED (to save you time)
- **VRR/FreeSync** (`nvfbvrr=1`): undone, no benefit.
- **Async surface upload** (`NVMTL_ASYNC_SURFACE_UPLOAD=1`) and **GPU boost `hold`** (`NVRM_610_BOOST=hold`): no proven gain on WindowServer (the first test was flawed; inconclusive). Not kept.
- **`NVRM_EVENT_WAIT=1`** for Chrome: no clear gain; the variation between runs (2.5% to 15% slow frames) is larger than the difference between variants.
- **Chrome flags** (`--enable-gpu-rasterization --ignore-gpu-blocklist --enable-zero-copy`): made it worse.
- **Removing AMFI args** and **switching Wi-Fi to `itlwm`**: do not (AirportItlwm works).
- **Correct test method for switching desktops from the top bar:** open Mission Control and CLICK the desktop thumbnails at the top (do not drag sideways or toggle ctrl+arrow), counting WindowServer frames per second (`debug.nvaccel_iop_flips`).

## 20. Chrome on heavy WebGL sites (e.g. landonorris.com)
**Symptom:** the site stutters on scroll, mostly right after loading. The same site is smooth on Windows with the same PC. Measured with a frame logger and real mouse-wheel scrolling: 2.5% to 15% of frames slower than 20 ms (median 7 ms; the spread between runs is large).
**What was found (profiling the Chrome GPU process):**
- The driver's execution thread (`nvmtl.execution`) is ~79% busy, waiting for the GPU to finish each submission (a busy-wait on the fence, `vk_common_WaitForFences`).
- The GPU-process main thread is ~52% busy copying textures written by the CPU into IOSurfaces (`setFragmentTexture` -> `nvmtlSurfaceIn`).
- GPU process total: ~160% CPU on that site.
**What made it WORSE (do not do this):** forcing GPU rasterization and zero-copy with `--enable-gpu-rasterization --ignore-gpu-blocklist --enable-zero-copy` raised slow frames to 53-72 frames over 20 ms and a 687 ms hitch. Hardware acceleration was already on, so the CPU path is the driver's texture upload, not a Chrome setting.
**What did not help:** `NVRM_EVENT_WAIT=1`, and the other `nvrm610.conf` switches tried (see item 19). `NVMTL_NO_BINDLESS=1` breaks Chrome (item 12).
**Conclusion:** the bottleneck is in the driver (waiting on the GPU and CPU-side texture copies), not in a configuration setting. Tip: close WebGL tabs you do not use.

## 21. Mission Control, desktop switching and windows with high CPU (WindowServer)
**Symptom:** Mission Control and animations stutter; WindowServer reaches 53-63% CPU.
**Cause:** WindowServer waits for each texture upload synchronously. The driver has a switch, off by default, that reduces this cost.
**Fix** (reboot afterwards):
```bash
sudo cp /Library/GPUBundles/nvmtl/nvrm610.conf /Library/GPUBundles/nvmtl/nvrm610.conf.before-hostpages
sudo python3 - <<'PY'
p='/Library/GPUBundles/nvmtl/nvrm610.conf'
s=open(p).read()
if '# --- my settings' not in s:
    s += '\n# --- my settings, kept on update ---\n# --- end my settings ---\n'
if 'NVMTL_HOST_PAGES_SHARE' not in s:
    s = s.replace('# --- end my settings ---','NVMTL_HOST_PAGES_SHARE=1\n# --- end my settings ---')
open(p,'w').write(s)
PY
```
**How to undo** (reboot afterwards):
```bash
sudo cp /Library/GPUBundles/nvmtl/nvrm610.conf.before-hostpages /Library/GPUBundles/nvmtl/nvrm610.conf
```
**Result:** Mission Control 53-63% -> 25-28% WindowServer CPU. Menus and Mission Control feel much smoother.

## 22. Known issues: what we tested, what we tried, and what is still unsolved
These problems are **not fixed**. Each one lists what was measured and what was tried, so you do not repeat it. Ideas and results are welcome.

**22.1 igloo.inc loses the WebGL context (driver bug).** About 2 s after loading, the GPU faults (`channel FAULTED`, `MMU fault addr 0x0 type FAULT_PDE`), the GPU process restarts, and Chrome blocks WebGL on that page ("caused context loss and was blocked"). Reproduced 5 out of 5 times in a clean Chrome profile.
- Found: the failing dispatch is ANGLE's `fixIndexBuffer` compute kernel (the two earlier dispatches complete); a slot the shader uses is not bound, so the address is 0. GPU and VRAM usage were low, so it is not load or memory.
- Tried, all still fail: `NVMTL_FC_SPEC`, `ASYNC_COMMIT=0`, `NO_BUFREUSE=1`, `GSUB_HOSTPTR_LIFT=0`, `RES2_WS=0`, `ZERO_FILL=0`, `GSUB_INFLIGHT=1`, `ARGBUF_SAMPLERS=1`. `NVMTL_NO_BINDLESS=1` shows "0 faults" only because Chrome dies earlier (`vkCreateGraphicsPipelines` fails). ANGLE on Vulkan is not allowed in Chrome for Mac. lldb and dtrace did not catch the failing call.
- Status: needs a fix in the driver (the unbound descriptor slot in `fixIndexBuffer`). No related NullMoth issue mentions igloo or `fixIndexBuffer`.

**22.2 Chrome stutters on heavy WebGL sites (landonorris.com).** See item 20. The driver waits on the GPU fence and copies CPU-written textures. Tried and no gain: `NVRM_EVENT_WAIT=1`; forcing GPU rasterization/zero-copy made it worse. Not tried: changing the driver's texture upload path.

**22.3 Switching desktops from the top of Mission Control is smoother than before but not 144 fps.** Measured about 65-75 frames/s with a few apps open (target 144), with 20-40 ms hitches. A 13 s profile showed ~60% of the time in Apple's CoreAnimation on the CPU (one Ryzen 3600 thread) and ~40% in the driver.
- Tried: the sysctl fix (item 9, a big improvement for Dock switching), host pages share (item 21), surface import cache (item 5), DOCP 3200 MHz (no effect on this, no harm either). "Reduce Motion" gave a better median but a 928 ms stall, so it was reverted.
- Not solved: the remaining cost is mostly Apple's CPU code, plus the driver's synchronous upload for WindowServer surfaces.

**22.4 Why the BAR1 hang stopped is not fully proven.** Blocking the NVMe drive fixed it (item 13), but we did not isolate which of the three changes (NVMe block, Global C-state off, PSU idle setting) did it, or whether the real cause is Windows Fast Startup, SSD firmware or NVMeFix.

**22.5 Inconclusive tests.** `NVMTL_ASYNC_SURFACE_UPLOAD=1` and `NVRM_610_BOOST=hold` for WindowServer. The first desktop-switching test was wrong (it did not click the top-bar desktops), so the conclusion was withdrawn. The valid method is in item 19. Retesting needs one reboot per variant.

**22.6 The Windows NVMe drive is invisible in macOS.** This is the price of the item 13 fix. Reading Windows files from macOS is not possible while the block is on.

**22.7 No Neural Engine on a Hackintosh.** Features that use it fall back to the CPU: Live Text analysis (`mediaanalysisd`) and Quick Look on video. We disabled them (items 11 and 15). They have no GPU/driver fix.

**22.8 iPhone Mirroring does not work.** The Mirroring app asks for the Mac password, then shows "Unable to connect to iPhone". Handoff and Continuity work (item 1), so the iPhone, Bluetooth and Wi-Fi links are fine.
- Tried: checking that Bluetooth is on in the iPhone (fixed Continuity, did not fix Mirroring); comparing AirportItlwm with ForbiddenItlwm (no report of Mirroring working on either, and an open ForbiddenItlwm issue about Screen Mirroring).
- Likely cause (not proven): the feature may need Apple hardware or Secure Enclave support that a Hackintosh does not have. We did not find a Hackintosh report of it working.
- Status: unsolved.

## License
This guide and the scripts in `scripts/` are licensed under [CC BY 4.0](LICENSE). You may copy and adapt them, as long as you give credit. The NullMoth driver is **not** part of this repository and keeps its own license.
