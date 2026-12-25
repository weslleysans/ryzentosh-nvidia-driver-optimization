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
| GPU | ASUS ROG Strix GeForce RTX 3070 OC (NVIDIA RTX 3070) |
| SSD (macOS) | Pichau PG512X, 512 GB SATA |
| RAM | 4x8 GB DDR4 (DOCP 3200 MHz) |
| Boot | OpenCore |
| Wi-Fi / Bluetooth | Intel AX200 (Wi-Fi 6 + Bluetooth), driver [ForbiddenItlwm](https://github.com/retropineaple/ForbiddenItlwm) 0.8.0-alpha.1 + BTLEAdvFixup 0.9.14 |
| Phone | iPhone 15 Pro (iPhone16,1), iOS 27.2.1 |
| Display | 1080p @ 144 Hz |


## How to use this guide
Every item has: symptom, cause, fix, **how to undo**, and measured result.
Do ONE item at a time, reboot when the item says so, and test before moving on.
Every `sudo` command below can be pasted into Terminal. Back up before changing anything (backups are already in the commands).
Safety rules:
- Never erase or format your Windows drive.
- If the Mac does not boot after an item: in the OpenCore menu (NullMoth "1401" USB stick) choose
  "Start once without NVIDIA driver", then apply the item's "How to undo".
- A driver update through the 1401 app overwrites items 4, 6 and 11. Reapply them afterwards. Recreating or updating the EFI
  with it removes the kernel patches of item 20: apply them again.

## Contents
1. [Network: Wi-Fi, Bluetooth, AirDrop, Instant Hotspot, Handoff, Continuity Camera and AWDL (Intel AX200 with ForbiddenItlwm)](#1-network-wi-fi-bluetooth-airdrop-instant-hotspot-handoff-continuity-camera-and-awdl-intel-ax200-with-forbiddenitlwm)
2. [Mission Control, desktop switching and windows with high CPU (WindowServer)](#2-mission-control-desktop-switching-and-windows-with-high-cpu-windowserver)
3. [Chrome stutters: turn on hardware acceleration](#3-chrome-stutters-turn-on-hardware-acceleration)
4. [Faster app launch (Vulkan dylib without 2,964 useless binds)](#4-faster-app-launch-vulkan-dylib-without-2964-useless-binds)
5. [Surface import cache (less CPU when switching desktops)](#5-surface-import-cache-less-cpu-when-switching-desktops)
6. [App icons missing in Spotlight search (build the driver plugin)](#6-app-icons-missing-in-spotlight-search-build-the-driver-plugin)
7. [Lock screen flickering/hanging (SIGFPE in loginwindow, VFX/AvatarKit)](#7-lock-screen-flickeringhanging-sigfpe-in-loginwindow-vfxavatarkit)
8. [Desktop (Space) switching freezing the mouse for ~100-300 ms](#8-desktop-space-switching-freezing-the-mouse-for-100-300-ms)
9. [Screen recording with OBS: use NVENC and turn off the preview](#9-screen-recording-with-obs-use-nvenc-and-turn-off-the-preview)
10. [Media analysis eating CPU and disk (Quick Look on video, `mediaanalysisd`)](#10-media-analysis-eating-cpu-and-disk-quick-look-on-video-mediaanalysisd)
11. [Chrome: WebGL2 sites losing the context (igloo.inc) and GPU crashes on video (two driver fixes)](#11-chrome-webgl2-sites-losing-the-context-iglooinc-and-gpu-crashes-on-video-two-driver-fixes)
12. [Boot hanging at `NVRM-xnu: bar1: placing BAR1` (the biggest problem; fixed by blocking the Windows NVMe drive in macOS)](#12-boot-hanging-at-nvrm-xnu-bar1-placing-bar1-the-biggest-problem-fixed-by-blocking-the-windows-nvme-drive-in-macos)
13. [DOCP/XMP in the BIOS (RAM from 2400 to 3200 MHz)](#13-docpxmp-in-the-bios-ram-from-2400-to-3200-mhz)
14. [Turn on TRIM on a generic SATA SSD](#14-turn-on-trim-on-a-generic-sata-ssd)
15. [Tested and DISCARDED (to save you time)](#15-tested-and-discarded-to-save-you-time)
16. [Known issues: what we tested, what we tried, and what is still unsolved](#16-known-issues-what-we-tested-what-we-tried-and-what-is-still-unsolved)
17. [Virtualization on an AMD Ryzen (Hypervisor.framework with AMDHV; Android emulator with GPU and all cores)](#17-virtualization-on-an-amd-ryzen-hypervisorframework-with-amdhv-android-emulator-with-gpu-and-all-cores)
18. [Docker Desktop on an AMD Ryzen Hackintosh](#18-docker-desktop-on-an-amd-ryzen-hackintosh)
19. [App icons reloading every time in Apps and Spotlight (stale icon index)](#19-app-icons-reloading-every-time-in-apps-and-spotlight-stale-icon-index)
20. [The whole Mac and Chrome stutter: write-combining is off (AMD kernel patch)](#20-the-whole-mac-and-chrome-stutter-write-combining-is-off-amd-kernel-patch)
21. [Slow Mac while the iPhone simulator is open (wallpaper crashing in a loop)](#21-slow-mac-while-the-iphone-simulator-is-open-wallpaper-crashing-in-a-loop)

---

## 1. Network: Wi-Fi, Bluetooth, AirDrop, Instant Hotspot, Handoff, Continuity Camera and AWDL (Intel AX200 with ForbiddenItlwm)
**Hardware:** ASUS TUF B550M-PLUS (WI-FI): Intel AX200 (Wi-Fi 6 + Bluetooth) and Realtek 2.5GbE. The cable (Realtek, `RTL812xLucy.kext`) works from the start. **Wi-Fi does NOT work with the default method, and AirDrop needs a driver that implements AWDL** (Apple's peer-to-peer Wi-Fi). Here is everything we tried, and the final setup.

| What we tried | Result |
|---|---|
| `itlwm.kext` 2.3.0 (the one shipped in the NullMoth 1401 EFI) | **Kernel panic in the network stack** (`soreceive`). Kept disabled (`Enabled = false`). |
| `itlwm` 2.3.0 rebuilt with the double-free fix (PR #1078 of [OpenIntelWireless/itlwm](https://github.com/OpenIntelWireless/itlwm)) + the HeliPort app | **The Mac stopped booting** (stuck right after the `placing BAR1` line). Reverted. Later we saw the same panic type in boots before this attempt, so it may not have been the only cause, but do not repeat it. |
| AirportItlwm 2.4.0-alpha ([`laobamac/itlwm`](https://github.com/laobamac/itlwm)) + boot-arg `itlwm_he=1` | Wi-Fi, Bluetooth and Handoff worked. **No AWDL**: AirDrop, Continuity Camera and Instant Hotspot did not. Replaced by the item below. |
| **ForbiddenItlwm 0.8.0-alpha.1** ([`retropineaple/ForbiddenItlwm`](https://github.com/retropineaple/ForbiddenItlwm)) + BTLEAdvFixup 0.9.14 (shipped in the same [releases](https://github.com/retropineaple/ForbiddenItlwm/releases)) | **WORKED. This is what we use.** An AirportItlwm fork with AWDL. |

**What works with ForbiddenItlwm** (macOS Tahoe 26.7.4, build 25G429, AX200):
- Wi-Fi 6 (802.11ax, 5 GHz, 160 MHz) through macOS's own Wi-Fi stack, with the Wi-Fi menu and no extra app.
- **AirDrop**, iPhone to Mac and Mac to iPhone.
- **Instant Hotspot**: the iPhone shows up in the Wi-Fi menu and connects to its 4G/5G with one click.
- Bluetooth (audio, devices), Handoff and Universal Clipboard. Handoff and Continuity need the **iPhone's Bluetooth turned ON**.
- The `awdl0` interface and the `llw0` interface (used by Continuity Camera) are created.
- **Continuity Camera** (iPhone as a webcam) in FaceTime, OBS and Chrome, over cable and Wi-Fi, with three extra fixes (see the Continuity Camera part at the end of this item).

**What does NOT work:** **iPhone Mirroring** (see 16.8), Sidecar and Universal Control (the driver's author lists them as not supported yet; we did not test them).

**Install** (do it on a USB stick copy of your EFI first, and keep a known-good EFI):
1. Check your macOS build with `sw_vers -buildVersion`: it must be one of the builds listed in the project's releases (we used 25G429). On another build the driver works as plain Wi-Fi.
2. Download from the project's releases page the **Tahoe** zips of `ForbiddenItlwm` and `BTLEAdvFixup`, plus `SHA256SUMS.txt`, and check the hashes (`shasum -a 256`).
3. Copy both `.kext` folders to `EFI/OC/Kexts/`.
4. In `config.plist`, `Kernel > Add`, in this order: `Lilu`, `IntelBluetoothFirmware`, `BlueToolFixup`, `BTLEAdvFixup`, `ForbiddenItlwm`. Give the last two `MinKernel` 25.0.0 and `MaxKernel` 25.99.99.
5. **Disable** (`Enabled = false`) `AirportItlwm.kext`, `itlwm.kext` and `IntelBTPatcher.kext`. Never load two Wi-Fi drivers together, and `IntelBTPatcher` and `BTLEAdvFixup` hook the same function (Lilu panics with two plugins on the same hook).
6. Boot-args: add `-btleadv` (needed for AirDrop). For Instant Hotspot also add `-btleadvlocalkeys -btleadvirklist`. If your Intel Bluetooth controller is `8087:0AAA` and hangs with `-btleadvirklist`, use `-btleadvswirk` next to it (ours is `8087:0029`, no problem). Keep `itlwm_he=1` (Wi-Fi 6).
7. Reboot.

**Check that it loaded:**
```bash
ioreg -l -w0 | grep -E '"ItlwmAWDL(InterfaceBuild|BuildCheck)"|"ITLAWDLCoex(Added|Channel|CountryLearned)"|"BTLEAdv(HookRouted|LocalKeys|IrkPatches)"'
ifconfig awdl0 | head -2
```
Expected: `forbidden-0.8.0-alpha.1`, `BuildCheck` = `verified`, `CoexAdded` = Yes, `CoexChannel` = 149, `BTLEAdvHookRouted` = 1 (and `LocalKeys`/`IrkPatches` = 1 with the hotspot flags). The card learns your country from a nearby router; until then AirDrop falls back to channel 6 (slow).
**AirDrop test:** on the iPhone set AirDrop to "Everyone for 10 minutes", send a file each way.
**How to undo:** restore the `config.plist` backup (or set `ForbiddenItlwm.kext` and `BTLEAdvFixup.kext` to `Enabled = false`, enable `AirportItlwm.kext` and `IntelBTPatcher.kext`, and remove the `-btleadv*` boot-args).
**Before a macOS update:** boot once without the `-btleadv*` flags (and with BTLEAdvFixup disabled), then update, then check that the new build is supported. The patches are in memory only; nothing is written to disk.
**Result:** Wi-Fi link 802.11ax / 160 MHz on channel 64; AirDrop and Instant Hotspot confirmed working; `networksetup -getairportnetwork` prints "not associated" even when connected (a read-out quirk).
**Rules:** never load `itlwm.kext` together with AirportItlwm/ForbiddenItlwm. It is experimental software that runs inside the macOS kernel: use a USB stick first.

### Continuity Camera (iPhone as a webcam): how we got it working
**Needs the ForbiddenItlwm setup above** (for the wireless part). Tested with an iPhone 15 Pro (iOS 27.2) on macOS 26.7.4. Works over the **USB cable** and over **Wi-Fi** in FaceTime, OBS and Chrome. Nothing in the sealed system volume or the EFI is changed: it is a per-user fix.

**Three separate causes, found one by one:**
1. **The Mac advertised no video codec, so the iPhone sent nothing** (black picture, `start stream failed ... timeout`). The log of `ContinuityCaptureAgent` says `No supportedPayloads for this hardware` and `Failed to create camera rules!`. `AVConference` only accepts HEVC when `-[VCHardwareSettingsMac canDoHEVC]` is true, and that returns false for the CPU family set by the usual OpenCore patch "Force CPUFAMILY_INTEL_PENRYN" (`hw.cpufamily` = `0x78ea4fbc`). Fix: make `hw.cpufamily` read as Skylake (`0x37fc219f`) **only inside `ContinuityCaptureAgent`** (a `DYLD_INSERT_LIBRARIES` interposer on `sysctlbyname`). Do not change the kernel patch.
2. **The picture froze after a moment** (every frame fails with `VideoDecoder_VTDecompressionCallback ... status=-12909`, `Decoder returned a NULL frame`). The agent asks VideoToolbox for a hardware-only HEVC decoder; the NVIDIA NVDEC HEVC decoder decodes key frames but returns `-12909` on every P frame of the iPhone's stream (we dumped the stream, rebuilt the format description, and decoded it in a test program: software decodes 100%, NVDEC only the key frames). Fix: the same interposer removes `RequireHardwareAcceleratedVideoDecoder` and sets `EnableHardwareAcceleratedVideoDecoder = false` in `VTDecompressionSessionCreateWithOptions`. The stream is 640x480, so software decoding is cheap. (It is also a bug worth reporting to the driver's author.)
3. **FaceTime, OBS and Photo Booth stay black if they are already open (or start less than ~1 s after the cable is plugged).** These apps read the camera list only when they launch. After the cable is plugged the Mac publishes the iPhone camera about 1 s later (right after the USB network interface appears, `wired:1`). macOS does send a "device connected" notification, but these apps ignore it. Workaround: plug the cable, wait about 3 s, and only then open the app (or restart it). There is an **optional** `holder` (`./install.sh --with-holder`) that keeps a camera session open while the iPhone camera exists, so the stream is already active; we **do not use it**, because it keeps the iPhone's camera on and connected all the time (battery). It needs camera permission, and macOS silently denies it to a program started directly by launchd (`Policy disallows prompt`), so the LaunchAgent starts it inside a hidden Terminal window.

**Wi-Fi speed:** over Wi-Fi we got only 3-4 frames/s (~260 kbps) while the router was on 5 GHz channel 64 / 160 MHz, because the card hops between the router channel and the AWDL channel (149). **Setting the router's 5 GHz channel to 149 (80 MHz max) fixed it**; the trade-off is 80 instead of 160 MHz for the rest of the network.

**Install the Continuity Camera fix** (source in [`scripts/continuity-camera/`](scripts/continuity-camera)):
```bash
cd scripts/continuity-camera && ./install.sh
```
Then plug the iPhone by cable (or use Wi-Fi after the first connection), lock it, hold it in landscape, and open FaceTime. Needs the Xcode command line tools to build the two small programs.
**Check:** `log stream --predicate 'process == "ContinuityCaptureAgent"'` shows `Created SW video decoder` and `videoRxAvgFrameRate` near 30, and no `NULL frame` lines.
**How to undo:** `./uninstall.sh` (restores Apple's service and removes the two LaunchAgents), or just reboot after deleting `~/Library/LaunchAgents/com.local.continuity*.plist`.
**Known limits:** Photo Booth does not show the picture (see 16.9); no iPhone Mirroring (item 16.8); the wireless-only start (no cable first) still needs the cable once because the phone reports `magic:0`; the fix lives in the agent only, so it does not change any other app's decoding.

### Continuity microphone (iPhone as a microphone)
Works **over the USB cable only** (over Wi-Fi the Mac does not publish the iPhone while it reports `magic:0`, same limit as the camera). The microphone is the audio device of the same `ContinuityCaptureAgent` as the camera, and **the camera fix above does not break it** (tested A/B with Apple's original service: same result).
- It appears in System Settings > Sound > Input as "<name>'s microphone" (type "Continuity Camera") about 2 s after the cable is plugged.
- **macOS keeps the previous input (for example the motherboard's Realtek)** when it appears, so recordings open on an input with no signal. An app that starts recording in those first ~2 s stays stuck on the old input until you click record again. Optional fix: `scripts/continuity-camera/install-mic-autoselect.sh` installs a tiny LaunchAgent that makes the iPhone microphone the default input as soon as it appears (event driven, no polling, ~0% CPU, about 5 MB). It only touches an input made by Apple whose name starts with "Microfone do " or contains "iPhone" (tested on a Portuguese system; other languages may need the name check adjusted). Undo: `uninstall-mic-autoselect.sh`.
- Tip: after plugging the cable wait about 3 s before pressing record.

## 2. Mission Control, desktop switching and windows with high CPU (WindowServer)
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

## 3. Chrome stutters: turn on hardware acceleration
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

**Chrome becomes slow again after a while (silent fall back to software rendering).** Even with acceleration on, if the Chrome GPU process crashes about 3 times (here it happened on YouTube and on heavy WebGL pages; both causes are fixed in item 11), Chrome gives up on the GPU **until it is restarted** and shows `--use-gl=disabled` / `--disable-gpu-compositing`. Then every page runs at ~16 fps (62 ms frames), even a 20 px square moving on a blank page. Check:
```bash
ps -Ao command | grep 'type=gpu-process' | grep -v grep | grep -o -E 'gpu-recent-crash-count=[0-9]+|use-gl=disabled'
```
If it prints `use-gl=disabled`, that is it. **Fix:** always start Chrome with `--disable-gpu-process-crash-limit`, so the GPU process restarts after each crash instead of being turned off. The switch is not in `chrome://flags` (Chromium treats it as a command-line/test option, and documents the 3-crash fallback in `content/browser/gpu/fallback.md`), and macOS has no permanent place for Chrome flags, so `scripts/chrome-gpu/install.sh` creates a small launcher app (`~/Applications/Chrome (GPU fixa).app`) that runs the normal Chrome with the flag; open Chrome from it (and put it in the Dock). Nothing inside Chrome.app is changed. Undo: `scripts/chrome-gpu/uninstall.sh`.
**Measured** (isolated Chrome, temporary profile, killing the GPU process 4 times): without the flag it ends in `use-gl=disabled` at 16.8 fps; with the flag it stays at 144 fps with the GPU on. A real site with a heavy mind map went from 16 to 144 fps idle and 139 fps while dragging, with no change to the site.

## 4. Faster app launch (Vulkan dylib without 2,964 useless binds)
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

## 5. Surface import cache (less CPU when switching desktops)
**Symptom:** switching desktops/Mission Control still burns CPU creating textures every frame.
**Cause:** WindowServer imports the same surface many times. The `NVMTL_SURF_IMPORT_CACHE` switch (off by default; the author asks you to check screenshots work first) caches the imports.
**Fix** (reboot afterwards; do item 2 first so the "my settings" block exists):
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
**Symptom:** in Spotlight (Cmd+Space) application rows show no icon. If the icons do appear but keep reloading, see [item 19](#19-app-icons-reloading-every-time-in-apps-and-spotlight-stale-icon-index).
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

## 7. Lock screen flickering/hanging (SIGFPE in loginwindow, VFX/AvatarKit)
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

## 8. Desktop (Space) switching freezing the mouse for ~100-300 ms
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

## 9. Screen recording with OBS: use NVENC and turn off the preview
**Cause:** OBS records with the x264 encoder (CPU), and its preview window redraws constantly (an idle OBS used ~50% of WindowServer).
**Fix:**
1. Encoder: OBS > Settings > Output > Advanced mode > Recording > Encoder "Dynamically Registered avc1 Video Encoder" (the driver's NVENC H.264).
2. Preview: with OBS closed, set `PreviewEnabled=false` in `~/Library/Application Support/obs-studio/user.ini` (copy the file first).
**How to undo:** set the encoder back to x264 / Simple mode, and `PreviewEnabled=true`.
**Result:** OBS CPU ~110% -> ~66%; WindowServer with OBS open ~50% -> ~31%. Tip: full-screen capture already costs ~35% of WindowServer, so close OBS when watching video.

## 10. Media analysis eating CPU and disk (Quick Look on video, `mediaanalysisd`)
**Symptom:** Quick Look (space bar) on heavy video makes the mouse lag; the SSD looks "slow" (~6000 transfers/s with the Photos app open).
**Cause:** Live Text analyzes every video frame (process `mediaanalysisd`) on the CPU, because a Hackintosh has no Neural Engine (~70% CPU, peak 100%).
**Fix:**
1. System Settings > General > Language & Region > turn off "Live Text".
2. Stop the service: `launchctl disable gui/$(id -u)/com.apple.mediaanalysisd`, then `launchctl bootout gui/$(id -u)/com.apple.mediaanalysisd` (or log out and in).
**How to undo:** turn "Live Text" back on, and `launchctl enable gui/$(id -u)/com.apple.mediaanalysisd`.
**Effect:** no automatic photo/video analysis (Live Text in images, content search in Photos).

## 11. Chrome: WebGL2 sites losing the context (igloo.inc) and GPU crashes on video (two driver fixes)
First check that hardware acceleration is on (item 3). Both problems below were driver defects and are fixed by replacing one
library each inside the driver bundle. For driver **3.4.1** only. Back up first:
```bash
sudo cp -Rp /Library/GPUBundles/NVMTLDriver.bundle ~/NVMTLDriver.bundle.before-item11
```

**11.1 igloo.inc (and any similar WebGL2 page): "Context Lost", blank page.**
The GPU log shows `channel FAULTED ... FAULT_PDE addr 0x0`. **Cause:** ANGLE stores a texture in a local struct and passes it
to a helper function; when the helper is long, Metal does not inline it. The driver's shader translator then writes a null
pointer and reads address 0. `sample()` was already handled, `read()` (`texelFetch`) was not. (Our earlier theory about
ANGLE's `fixIndexBuffer` was wrong.) Reported as [NullMoth #790](https://github.com/nullmoth/nvidia-macos-driver/issues/790).
**Fix:** [`patches/translator-stored-texture-read.patch`](patches/translator-stored-texture-read.patch) (includes tests;
licence LGPL-3.0-or-later, like the translator). When the normal translation reads a null local, it translates again with
the helpers inlined. Build (needs Rust, we used 1.98.1):
```bash
git clone https://github.com/nullmoth/nvidia-macos-driver && cd nvidia-macos-driver && git checkout 9b26f25
git apply /path/to/translator-stored-texture-read.patch
cd translator && cargo build --release --manifest-path wrapper/Cargo.toml --target-dir target
```
Install `target/release/libnvmtl_translate.dylib` with the commands in 11.3.
**Result:** igloo.inc scrolled to the end at 141-143 fps with 0 crashes (before: it crashed every run). In the translator's
test suite, the same 5 tests fail before and after; shaders without the defect translate byte for byte as before.

**11.2 Chrome's GPU process crashes a few seconds into a video (YouTube, VP9/AV1), `exit_code=5`.**
**Cause:** the driver's video decoder hands Chrome frames without IOSurface backing.
[NullMoth #772](https://github.com/nullmoth/nvidia-macos-driver/issues/772), already fixed upstream by
[PR #774](https://github.com/nullmoth/nvidia-macos-driver/pull/774), not yet in a release.
**Fix:** build `libnvencvt.dylib` from the source of your installed version plus PR #774 (about 10 lines in
`vendor/nvenc/vt/nvencvt_dec.c`), with the same compiler line as `build/build_nvencvt.sh`, and install it as in 11.3.
**Result:** YouTube in the normal Chrome, no flags: 2 crashes in 26 s before, 0 after; 4K60 AV1 decoded by the card
(1456 frames, 35 dropped). Once a release includes PR #774, skip this.

**11.3 Install** (copy as a new file, then rename, so programs that are running keep the old one):
```bash
B=/Library/GPUBundles/NVMTLDriver.bundle
NEW=/path/to/the/new.dylib        # libnvmtl_translate.dylib or libnvencvt.dylib
F="$B/Contents/MacOS/$(basename "$NEW")"
sudo cp "$NEW" "$F.new" && sudo chown root:wheel "$F.new" && sudo chmod 755 "$F.new" && sudo mv "$F.new" "$F"
sudo codesign -f -s - $B && codesign --verify --strict $B && echo signature OK
```
Reopen Chrome (log out to make WindowServer use the new translator).
**How to undo:**
```bash
sudo mv /Library/GPUBundles/NVMTLDriver.bundle ~/NVMTLDriver.bundle.replaced
sudo cp -Rp ~/NVMTLDriver.bundle.before-item11 /Library/GPUBundles/NVMTLDriver.bundle
```
**Heavy sites that stutter on scroll (landonorris.com):** that was item 20.

## 12. Boot hanging at `NVRM-xnu: bar1: placing BAR1` (the biggest problem; fixed by blocking the Windows NVMe drive in macOS)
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

## 13. DOCP/XMP in the BIOS (RAM from 2400 to 3200 MHz)
**Symptom:** RAM running below what the kit supports. **Fix:** BIOS > enable DOCP (3200 profile). **Measured result (4 DIMMs, Ryzen 5 3600):** 1-thread read 12.3 -> 25.7 GB/s; total ~25 -> ~39 GB/s. No panic and no BAR1 hang. **How to undo:** disable DOCP or "Load Optimized Defaults" (then re-check Above 4G, Resizable BAR, CSM off). If the BIOS gives no video: Clear CMOS. Before DOCP, a ~4 s panic in logd had been blamed on overclocked memory; it did not come back.

## 14. Turn on TRIM on a generic SATA SSD
macOS shows "TRIM Support: No" on SSDs it does not recognize. `sudo trimforce enable` turns TRIM on and **reboots the Mac by itself**. Gain: the SSD keeps its write speed over time. Small risk: bad firmware on cheap SSDs can misbehave; look up reports for your model first. **How to undo:** `sudo trimforce disable`.

## 15. Tested and DISCARDED (to save you time)
- **VRR/FreeSync** (`nvfbvrr=1`): undone, no benefit.
- **The "Shaneee" PAT patch** on macOS 26 with this driver: the driver fails to start (`RmInitAdapter`). Use the one in item 20.
- **Faster VRAM clearing in the `NVRMFB` kext** (write-combined) and **building the Metal plugin with `-O2`**: no measurable gain before item 20.
- **Async surface upload** (`NVMTL_ASYNC_SURFACE_UPLOAD=1`) and **GPU boost `hold`** (`NVRM_610_BOOST=hold`): no proven gain on WindowServer (the first test was flawed; inconclusive). Not kept.
- **`NVRM_EVENT_WAIT=1`** for Chrome: no clear gain; the variation between runs (2.5% to 15% slow frames) is larger than the difference between variants.
- **Chrome flags** (`--enable-gpu-rasterization --ignore-gpu-blocklist --enable-zero-copy`): made it worse.
- **Chrome `--disable-features=SkiaGraphite` and `--use-angle=gl`**: they look like a big win in an fps meter (scrolling a heavy WebGL site 96 -> 118 fps) but the page **does not draw at all** (blank screen). Always check a screenshot, not only fps. Not usable.
- **Chrome raster/canvas flags** (`--disable-gpu-rasterization`, `--disable-accelerated-2d-canvas`, `--num-raster-threads=8`, `--disable-zero-copy`) and driver variables for Chrome (`NVMTL_ASYNC_TEX_UPLOAD`, `NVMTL_GSUB_INFLIGHT=2/4`, `NVMTL_PRESENT_INLINE`, `NVMTL_ASYNC_COMMIT`, `NVRM_610_BOOST=hold`): no change when scrolling a heavy WebGL site (all within noise, ~95-105 fps). The limit is the Chrome GPU-process main thread (`CrGpuMain`, ~100% busy: frame composition + WebGL + raster, ~1500 GPU submits per second at 0.15-0.3 ms each in the driver). Measured with isolated Chrome + `chrome://tracing` categories over DevTools (`Tracing.start`).
- **Removing AMFI args** and **switching Wi-Fi to `itlwm`**: do not (ForbiddenItlwm works).
- **Correct test method for switching desktops from the top bar:** open Mission Control and CLICK the desktop thumbnails at the top (do not drag sideways or toggle ctrl+arrow), counting WindowServer frames per second (`debug.nvaccel_iop_flips`).
- **AMDZenHV for Docker Desktop:** it boots the Android emulator (item 17 before this change) but the Docker Desktop VM never starts (0% CPU, empty console); the Docker HyperKit engine refuses `AuthenticAMD`. AMDHV runs both. Do not enable both kexts.
- **Emulator `-gpu host` with the stock SDK files:** hangs (LLVM clash) or shows a black window; `-gpu host -feature -Vulkan` stops the hang but the guest stays offline. Fixed by the three steps of item 17.
- **`amdhv_asid=0` boot-arg, running Docker at the same time, uptime-dependent boots, a kext reset race** (all tried while chasing the 4-core boot failure): none was the cause. The cause was the vCPU numbering (item 17).
- **Naming the vCPU threads to order them** (`pthread_getname_np` in `hv_vcpu_create`): the QEMU threads have no name yet at that moment. Sorting by thread address works.

## 16. Known issues: what we tested, what we tried, and what is still unsolved
Unless marked SOLVED, these problems are **not fixed**. Each one lists what was measured and what was tried, so you do not repeat it. Ideas and results are welcome.

**16.1 (SOLVED, item 11.1) igloo.inc loses the WebGL context.** The cause was in the driver's shader translator.

**16.2 (SOLVED, item 20) Chrome stutters on heavy WebGL sites (landonorris.com).** The cause was write-combining being off.

**16.3 Switching desktops from the top of Mission Control is smoother than before but not 144 fps.** Measured about 65-75 frames/s with a few apps open (target 144), with 20-40 ms hitches. A 13 s profile showed ~60% of the time in Apple's CoreAnimation on the CPU (one Ryzen 3600 thread) and ~40% in the driver.
- Tried: the sysctl fix (item 8, a big improvement for Dock switching), host pages share (item 2), surface import cache (item 5), DOCP 3200 MHz (no effect on this, no harm either). "Reduce Motion" gave a better median but a 928 ms stall, so it was reverted.
- Not solved: the remaining cost is mostly Apple's CPU code, plus the driver's synchronous upload for WindowServer surfaces.

**16.4 Why the BAR1 hang stopped is not fully proven.** Blocking the NVMe drive fixed it (item 12), but we did not isolate which of the three changes (NVMe block, Global C-state off, PSU idle setting) did it, or whether the real cause is Windows Fast Startup, SSD firmware or NVMeFix.

**16.5 Inconclusive tests.** `NVMTL_ASYNC_SURFACE_UPLOAD=1` and `NVRM_610_BOOST=hold` for WindowServer. The first desktop-switching test was wrong (it did not click the top-bar desktops), so the conclusion was withdrawn. The valid method is in item 15. Retesting needs one reboot per variant.

**16.6 The Windows NVMe drive is invisible in macOS.** This is the price of the item 12 fix. Reading Windows files from macOS is not possible while the block is on.

**16.7 No Neural Engine on a Hackintosh.** Features that use it fall back to the CPU: Live Text analysis (`mediaanalysisd`) and Quick Look on video. We disabled them (item 10). They have no GPU/driver fix.

**16.8 iPhone Mirroring does not work.** The Mirroring app asks for the Mac password, then shows "Unable to connect to iPhone". Wi-Fi, Bluetooth, AirDrop, Instant Hotspot and Handoff work (item 1), and the AWDL interface is up, so the radio links are fine.
- Tried: checking that Bluetooth is on in the iPhone (fixed Continuity, did not fix Mirroring); AirportItlwm and then ForbiddenItlwm (AirDrop works, Mirroring still fails; the ForbiddenItlwm project has an open issue about Screen Mirroring).
- Known workaround, not used: the community project **Mirra** (`eiyuumiru/Mirra`) makes Mirroring work on a Hackintosh, but it needs a **second iPhone with a jailbreak** as a "bridge" for the cryptographic part a T2 chip would do, partly disabled SIP, and working AWDL. We have no jailbroken iPhone, so we did not test it.
- Likely cause (not proven): the feature needs Apple hardware (T2/Secure Enclave) that a Hackintosh does not have.
- Status: unsolved.

**16.9 Photo Booth shows a black picture with the Continuity Camera.** FaceTime, OBS and Chrome show the iPhone camera (item 1), but Photo Booth only shows black.
- Measured: Photo Booth does start the stream (the agent receives ~30 frames/s), but its own Core Image rendering fails: about 490 `-[CIContext(CIRenderDestination) _startTaskToRender:...] The destination is nil` errors.
- Ruled out: the camera and network (other apps work), the decoder fix, and OpenGL (an OpenGL-on-Metal context, a Core Image context on it, and IOSurface textures in BGRA, `2vuy` and `yuvs` all work in a test program). The frames are `2vuy` 1920x1080 with an IOSurface, which is normal.
- Status: unsolved; looks like a rendering problem inside Photo Booth on this GPU stack. Low priority since other apps work.

## 17. Virtualization on an AMD Ryzen (Hypervisor.framework with AMDHV; Android emulator with GPU and all cores)
**Symptom:** the Android emulator fails with `HVF error: HV_ERROR` (in software mode, `-accel off`, it is unusable) and Docker Desktop cannot start its VM. **Cause:** on AMD CPUs macOS reports `kern.hv_support: 0`, because Apple's Hypervisor.framework only supports Intel VT-x.
**Fix:** the kext **AMDHV 0.7.2** ([nofendian17/amdhv](https://github.com/nofendian17/amdhv), MIT) implements AMD-V (SVM) with nested paging behind the unmodified Hypervisor.framework. It replaced AMDZenHV in this guide (see item 15: AMDZenHV boots the emulator but Docker Desktop's VM never starts).
1. In the BIOS, turn on **SVM Mode**.
2. Build the kext (`make kext` in the project; needs the Xcode command line tools) and copy `AMDHV.kext` to `EFI/OC/Kexts/`.
3. In `config.plist`, add an entry under Kernel > Add: `BundlePath` `AMDHV.kext`, `ExecutablePath` `Contents/MacOS/AMDHV`, `PlistPath` `Contents/Info.plist`, `Arch` `x86_64`, `Enabled` true. If you had AMDZenHV, set it to `Enabled` false: the two do not work together.
4. Add the boot-args `amdhv_enable_svm=1 amdhv_hv=1`.
5. Reboot, then check: `sysctl kern.hv_support` must print `1`, and `sudo build/amd-info` must show SVM active on every CPU. Start Docker or the emulator only after the boot has finished.
Test it first from a separate USB stick with its own EFI, and keep an EFI without the kext: a kernel bug is a panic.

**Docker Desktop:** it works with this same kext and no other change; it has its own item, [18. Docker Desktop on an AMD Ryzen Hackintosh](#18-docker-desktop-on-an-amd-ryzen-hackintosh).

**Android emulator with the host GPU and all cores.** With AMDHV the emulator boots in hardware mode, but three problems appear when you want the RTX GPU (`-gpu host`) instead of the slow software renderer. All three are fixed without touching the kext:
- **Hang at start (the emulator is killed after ~50 s).** The emulator loads `lib64/vulkan/libLLVM.dylib` (LLVM 21, used by the software Vulkan) in the same process in which the NVIDIA driver loads Apple's own LLVM. Both register the same LLVM command-line options and the main thread loops forever in `llvm::cl::AddLiteralOption`. Fix: `mv ~/Library/Android/sdk/emulator/lib64/vulkan/libLLVM.dylib libLLVM.dylib.off` (run it from that folder). The software Vulkan modes stop working; `-gpu swiftshader_indirect` does not need that file. Updating the emulator in the SDK Manager can bring the file back: repeat the `mv`.
- **The emulator window is black** although the guest runs (`adb exec-out screencap` is normal). The guest textures are correct; the shader gfxstream uses to draw them into the window renders black on this driver (and the first draw returns `GL_INVALID_OPERATION`). The hook [`scripts/android-emulator/window-blit.c`](scripts/android-emulator/window-blit.c) replaces only that draw call by a `glBlitFramebuffer` of the same texture. Measured on the guest while scrolling the launcher: median frame 22 ms with the GPU and the hook, against 150 ms with `swiftshader_indirect`; the window is also visibly smoother.
- **With 4 or more cores the boot fails about 4 times out of 5** (adb stays `offline`, the log shows `Unimplemented handler`); with 1 or 2 cores it always works. The kext's own trace showed that in the bad boots the BIOS ran on a vCPU other than vCPU 0. The kext numbers the vCPUs in the order the QEMU threads call `hv_vcpu_create`, and the threads race. The hook [`scripts/android-emulator/vcpu-order.c`](scripts/android-emulator/vcpu-order.c) makes that call in thread-creation order (it sorts the threads by their address; this is an assumption that we confirmed only by the result). Result: 8 boots out of 8 with 4 cores (it was about 1 in 5), and `adb shell nproc` prints 4.
Use both hooks through the launcher [`scripts/android-emulator/run-emulator.sh`](scripts/android-emulator/run-emulator.sh) (`./run-emulator.sh <AVD name>`; it builds the two dylibs the first time and reads the number of cores from the AVD). Stop the emulator with `adb emu kill`; do not use `pkill` (it leaves a crash dialog that blocks the next boot), and if a hung emulator does not answer, `kill -9` its pid.

**Measured result (Ryzen 5 3600, macOS 26.7.4):** `kern.hv_support` 0 -> 1; Docker Desktop runs; Android emulator (Pixel, Android 36, x86_64) boots in about 60 s with the RTX 3070 (`GLES: NVIDIA GeForce RTX 3070 (NVMTL over NVK)`), 4 cores and a visible window.
**How to undo:** set the AMDHV entry to `Enabled` false (or restore the previous `config.plist`), remove the boot-args, reboot; rename `libLLVM.dylib.off` back.
**Open points:** why the gfxstream shader draws black on the NVMTL driver is not known (the blit is a workaround, not a fix), and the thread-address ordering of `vcpu-order.c` is an unproven assumption. See also item 15.

## 18. Docker Desktop on an AMD Ryzen Hackintosh
**Symptom:** Docker Desktop installs and opens, but the engine never becomes ready: with Apple's Virtualization.framework the Linux VM does not boot (0% CPU, empty console, the API does not answer), and the older HyperKit engine stops with `Unknown cpu vendor "AuthenticAMD"` (HyperKit only accepts Intel). **Cause:** Docker Desktop runs its Linux VM through macOS virtualization, and on an AMD CPU macOS reports `kern.hv_support: 0`. This is the same limit as item 17; Docker needs nothing else from it.
**Fix:** load the **AMDHV** kext (steps 1-5 of [item 17](#17-virtualization-on-an-amd-ryzen-hypervisorframework-with-amdhv-android-emulator-with-gpu-and-all-cores): BIOS SVM Mode, kext in `EFI/OC/Kexts`, `config.plist` entry, boot-args `amdhv_enable_svm=1 amdhv_hv=1`). After that Docker Desktop needs no setting at all. You do **not** need the Android emulator parts of item 17 (`libLLVM`, `window-blit`, `vcpu-order`): those are only for the emulator.
**Steps:**
1. Do steps 1-5 of item 17 and confirm `sysctl kern.hv_support` prints `1`.
2. Install Docker Desktop for Mac (the Intel/x86_64 build; we used 4.103) and open it **after** the boot has finished. Leave the default engine (Virtualization.framework).
3. Test: `docker run --rm hello-world`, then `docker run --rm --platform linux/amd64 alpine uname -m` (must print `x86_64`), and optionally `docker run --rm -d -p 8080:80 nginx` followed by `curl -sI http://localhost:8080` (HTTP 200).
**Measured result (Ryzen 5 3600, macOS 26.7.4, Docker Desktop 4.103, server 29.10.2):** the engine is ready in about 5 s after opening Docker, and all three tests pass. It also runs at the same time as the Android emulator.
**Tested and discarded:** AMDZenHV (the kext used before AMDHV in item 17) does not work for Docker: the VM never boots. Do not enable both kexts. Docker's HyperKit engine does not work on AMD at all.
**Not tested:** Docker on a Hackintosh with Apple-silicon (`linux/arm64`) images, Docker alternatives (colima, Kiri) and other Docker Desktop versions. If Docker does not start, check `sysctl kern.hv_support` first: it must be `1`.
**How to undo:** same as item 17 (disable the AMDHV entry and the boot-args, reboot). Docker Desktop then stops working, since it has no AMD-compatible engine.

## 19. App icons reloading every time in Apps and Spotlight (stale icon index)
**Symptom:** icons do appear, but the Apps window (and Spotlight) draws them all again, one by one, over and over, instead of loading them once. This is different from item 6, where icons are missing.
**Cause:** macOS keeps drawn icons in a cache with an index file (`store.index`). On our machine that index was deleted and recreated while Spotlight was open, and Spotlight kept using the deleted one. It found nothing there and asked the icon service (`iconservicesagent`) for every icon; each time the list of installed apps had changed (installing, updating or building an app), the service redrew all of them. A process using the current index simply reuses the saved icons. This is macOS code, not the NVIDIA driver.
**Check:** the two numbers must be equal. If they differ, Spotlight is on an old index:
```bash
I="$(getconf DARWIN_USER_CACHE_DIR)com.apple.iconservices/store.index"
echo "current: $(stat -f %i "$I")"
echo "Spotlight: $(lsof -p "$(pgrep -x Spotlight)" 2>/dev/null | awk '/store\.index/{print $(NF-1)}')"
```
**Fix:** restart only Spotlight. It comes back by itself; no reboot or logout, and nothing is deleted:
```bash
killall Spotlight
```
**Measured result (Apps window, right after a change in the app list):** icons rejected and redrawn 78 -> 0. A screenshot about 0.7 s after opening the window showed every visible icon ready. Confirmed by the user.
**It can come back:** we do not know what deleted the index. If the icons start reloading again, run the check and the fix again.
**If you build apps with Xcode:** Mac builds register themselves as installed apps, and each one changes the app list (about 100 times in one day here). Naming the build folder `something.noindex` keeps Spotlight from indexing it and cuts most of that down (some registrations still happen).
**Tested and discarded:** changing the driver to draw icons faster: only the first draw after the icon service starts improved (4.7 -> 3.1 s) and nothing changed after that. Undone, since it did not address the cause.
**How to undo:** nothing to undo; no file or setting is changed.

## 20. The whole Mac and Chrome stutter: write-combining is off (AMD kernel patch)
**NVIDIA cards only. With a Radeon this hangs the GPU.** Test on a spare USB stick first and keep a working EFI.

**Symptom:** everything is a bit heavy: scrolling heavy sites in Chrome, opening windows. A new 2560x1440 surface took 20 ms.
**Cause:** the OpenCore kernel patch `Algrey / Zormeister | _mtrr_update_action | Fix PAT | 15.0+` sets PAT slot 6 to
uncached (UC-). macOS uses that slot for write-combining, so every write-combined mapping on the Mac was uncached: the
CPU wrote to the card 8 bytes at a time.
**Fix (two kernel patches):**
1. PAT slot 6 = write-combining: one byte in the Replace value
   (`89c0b806010700ba060107000f309090` -> `89c0b806010700ba060101000f309090`), as proposed in
   [AMD_Vanilla PR #216](https://github.com/AMD-OSX/AMD_Vanilla/pull/216).
2. **Do not use patch 1 alone.** With it, the GPU read about 6.7% wrong (stale) pixels from IOSurfaces in RAM that ask for
   write-combine. The second patch, on `com.apple.iokit.IOSurface` (`IOSurface::parse_properties`), creates those surfaces
   in the normal, coherent mode. The other cache modes are unchanged.

[`scripts/pat-wc/pat-wc.py`](scripts/pat-wc/pat-wc.py) applies both to the `config.plist` you name and keeps a backup:
```bash
python3 scripts/pat-wc/pat-wc.py /Volumes/YOUR-STICK/EFI/OC/config.plist
```
Reboot from that EFI.

| Measured (Ryzen 5 3600, RTX 3070, macOS 26.7.4) | Before | After |
|---|---|---|
| New 2560x1440 surface | 20.3 ms | 2.1 ms |
| landonorris.com scrolling in Chrome | 99 fps | 128 fps |
| Slowest 1% of frames on that site | ~28 ms | ~16 ms |
| Frames over 16.7 ms, same scroll | ~97 | ~11 |

A pixel-integrity test of IOSurfaces and Metal buffers gave 0 errors, with no GPU fault. It is in daily use since 2026-12-24,
so it is young: patch 2 covers IOSurfaces, and another driver that relies on write-combined RAM outside them is not ruled out.
Verified on macOS build 25G429 only (the byte patterns change between versions).
**How to undo:** copy `config.plist.before-pat-wc` back over `config.plist` (from macOS, another system or another stick).

## 21. Slow Mac while the iPhone simulator is open (wallpaper crashing in a loop)
**Symptom:** the Mac and Chrome get slower and `ReportCrash` uses most of one CPU core.
**Cause:** the default iOS 26 wallpaper in the Xcode simulator (`MercuryPosterExtension`) crashes about every 2 s here, and
macOS analyses every crash.
**Fix:** in the simulator: lock the screen, long press, **+**, **Color**, add it and set it as the wallpaper.
**Result:** ReportCrash 81% -> 0% CPU; the same Chrome scroll test went from ~89 to ~97 fps (measured before item 20).
A new or erased simulator goes back to the default wallpaper: change it again.
**How to undo:** choose the original wallpaper in the simulator's gallery.

## Credits
This guide only documents how we set things up and what we measured. The hard work was done by others:
- **[ForbiddenItlwm](https://github.com/retropineaple/ForbiddenItlwm)** and **BTLEAdvFixup** (AWDL, AirDrop, Instant Hotspot and Continuity Camera over Intel Wi-Fi), by `retropineaple` and contributors. GPL-2.0.
- **[itlwm / AirportItlwm](https://github.com/OpenIntelWireless/itlwm)** by OpenIntelWireless, and the AirportItlwm fork by [laobamac](https://github.com/laobamac/itlwm). GPL-2.0.
- **[IntelBluetoothFirmware](https://github.com/OpenIntelWireless/IntelBluetoothFirmware)** (OpenIntelWireless) and **[Lilu](https://github.com/acidanthera/Lilu)** (Acidanthera).
- **[AMDHV](https://github.com/nofendian17/amdhv)** by nofendian17, MIT (AMD-V for Hypervisor.framework, item 17), and **[AMDZenHV (AMDZen)](https://github.com/Dino-VN/AMDZen)** by Dino-VN, the first kext we tried (it boots the emulator but not Docker).
- **[AMD_Vanilla](https://github.com/AMD-OSX/AMD_Vanilla)** and the author of PR #216 (the write-combining PAT byte, item 20).
- **[metal2vulkan](https://github.com/steelbrain/metal2vulkan)** by Anees Iqbal, the base of the driver's shader translator (item 11.1).
- **[NullMoth NVIDIA driver](https://github.com/nullmoth/nvidia-macos-driver)** (see the top of this guide).

## License
This guide and the scripts in `scripts/` are licensed under [CC BY 4.0](LICENSE). The file in `patches/` changes the LGPL-3.0-or-later translator and keeps that license. You may copy and adapt them, as long as you give credit. The NullMoth driver is **not** part of this repository and keeps its own license.
