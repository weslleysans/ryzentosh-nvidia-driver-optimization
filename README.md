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

## What is inside
[`docs/GUIDE.md`](docs/GUIDE.md) (English, default) and [`docs/GUIDE-pt-BR.md`](docs/GUIDE-pt-BR.md) (Português). Every item has: symptom, cause, fix, **how to undo**, and measured result.

Highlights:
- **Boot hangs at `NVRM-xnu: bar1: placing BAR1`** fixed by blocking `IONVMeFamily` so macOS does not touch the Windows NVMe drive.
- Desktop switching freezes (WindowServer waiting on the accelerator lock) fixed with a sysctl.
- Lock screen crash (SIGFPE in loginwindow) and Spotlight icons fixed.
- Faster app launch, OBS recording with NVENC, DOCP 3200 MHz, TRIM on a generic SATA SSD.
- A list of things that were tested and **did not help**.

## Safety
- Do one item at a time and test before the next.
- Keep a backup of your EFI folder and `config.plist`. Never format or touch your Windows drive.
- These are one person's results on one machine. Your hardware may behave differently. Use at your own risk.
