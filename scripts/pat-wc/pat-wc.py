#!/usr/bin/env python3
"""Turn write-combining back on for an AMD Hackintosh with an NVIDIA card (guide item 20).

Edits ONE OpenCore config.plist that you name, after saving a copy next to it.
  python3 pat-wc.py /Volumes/USB/EFI/OC/config.plist          apply
  python3 pat-wc.py /Volumes/USB/EFI/OC/config.plist --check  only report

NVIDIA only: with a Radeon card this hangs the GPU. Try it on a spare USB stick first.
Tested only on macOS 26.7.4 (25G429).
"""
import os, plistlib, shutil, sys

FIND_PAT = bytes.fromhex("89c081e2ffff00ff81ca000000000f30")
OLD_PAT = bytes.fromhex("89c0b806010700ba060107000f309090")  # PA6 = UC-  (AMD_Vanilla "Algrey" 15.0+)
NEW_PAT = bytes.fromhex("89c0b806010700ba060101000f309090")  # PA6 = WC   (AMD_Vanilla PR 216)

IOSURFACE = {
    "Arch": "x86_64", "Base": "", "Count": 1, "Enabled": True, "Identifier": "com.apple.iokit.IOSurface",
    "Comment": "IOSurface::parse_properties | write-combine surfaces become normal (coherent) | 25.x",
    "Find": bytes.fromhex("41b8000f0000442345c831c04181f8000a0000410f42c089839c000000"),
    "Replace": bytes.fromhex("8b45c825000f00003d00040000750231c089839c0000003d000a000090"),
    "Mask": b"", "ReplaceMask": b"", "Limit": 0, "Skip": 0,
    "MinKernel": "25.0.0", "MaxKernel": "25.99.99",
}


def main():
    args = [a for a in sys.argv[1:] if a != "--check"]
    check = "--check" in sys.argv
    if len(args) != 1:
        sys.exit(__doc__)
    path = args[0]
    with open(path, "rb") as f:
        cfg = plistlib.load(f)
    patches = cfg["Kernel"]["Patch"]

    pat = [p for p in patches if p.get("Enabled") and p.get("Find") == FIND_PAT]
    if len(pat) != 1 or pat[0]["Replace"] not in (OLD_PAT, NEW_PAT):
        sys.exit("Expected exactly one enabled 'Fix PAT' patch for macOS 15+ (Algrey variant). Nothing changed.")
    surf = [p for p in patches if p.get("Find") == IOSURFACE["Find"]]
    has_pat = pat[0]["Replace"] == NEW_PAT
    has_surf = bool(surf) and surf[0].get("Enabled") and surf[0].get("Replace") == IOSURFACE["Replace"]
    print("PA6 = WC patch:  ", "on" if has_pat else "off")
    print("IOSurface patch: ", "on" if has_surf else "off")
    if check or (has_pat and has_surf):
        return

    backup = path + ".before-pat-wc"
    if os.path.exists(backup):
        sys.exit(f"{backup} already exists; move it away first. Nothing changed.")
    shutil.copy2(path, backup)
    pat[0]["Replace"] = NEW_PAT
    pat[0]["Comment"] = "Algrey / Zormeister (PA6 = WC, NVIDIA only) | _mtrr_update_action | Fix PAT | 15.0+"
    if surf:
        surf[0].update(IOSURFACE)
    else:
        patches.append(dict(IOSURFACE))
    with open(path, "wb") as f:
        plistlib.dump(cfg, f, sort_keys=False)
    print(f"Done. Backup: {backup}\nBoot from this EFI. To undo, copy the backup over config.plist.")


main()
