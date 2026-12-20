#!/bin/bash
# Android emulator on a Ryzen Hackintosh with the host GPU (NullMoth driver), no black window, all cores.
# Usage: ./run-emulator.sh <AVD name> [extra emulator args]   (stop it with: adb emu kill)
# Needs AMDHV loaded (item 17) and, once: mv <sdk>/emulator/lib64/vulkan/libLLVM.dylib libLLVM.dylib.off
AVD="${1:?usage: run-emulator.sh <AVD name> [emulator args]}"; shift
D="$(cd "$(dirname "$0")" && pwd)"
EMU="${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}/emulator/emulator"
[ -f "$D/window-blit.dylib" ] || clang -dynamiclib -o "$D/window-blit.dylib" "$D/window-blit.c" -framework OpenGL -Wno-deprecated || exit 1
[ -f "$D/vcpu-order.dylib" ]  || clang -dynamiclib -o "$D/vcpu-order.dylib"  "$D/vcpu-order.c"  -framework Hypervisor -lpthread || exit 1
# number of vCPUs: -cores N if given, else hw.cpu.ncore from the AVD
N=$(echo " $* " | sed -n 's/.* -cores \([0-9]*\) .*/\1/p')
[ -z "$N" ] && N=$(sed -n 's/^hw.cpu.ncore *= *//p' "$HOME/.android/avd/$AVD.avd/config.ini")
VCPUORDER_N=$N DYLD_INSERT_LIBRARIES="$D/window-blit.dylib:$D/vcpu-order.dylib" \
  exec "$EMU" -avd "$AVD" -gpu host -no-metrics -crash-report-mode disabled "$@"
