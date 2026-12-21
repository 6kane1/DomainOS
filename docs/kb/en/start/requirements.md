---
id: requirements
title: Which PC it is for
section: start
order: 20
summary: Windows 11 Pro 25H2 or 26H2 (builds 26200 or 26300), administrator rights, a power cable and internet; 24H2 and other editions are refused before any change.
sources: [README.md, playbook/playbook.conf, setup/src/setup.cpp]
---
## Windows

| Version | Build | Security updates from Microsoft (Pro) | Domain OS |
|---|---|---|---|
| 26H2 | 26300 | until October 2028 | supported |
| 25H2 | 26200 | until October 2027 | supported |
| 24H2 | 26100 | ended in October 2026 | not supported |

- **Pro only.** On Home and other editions the PC check of Domain OS Setup says no, before any change. Setup does not install on builds other than 26200 and 26300.
- **24H2 is not supported**: its security updates have ended. Update Windows first: Settings > Windows Update installs 25H2 or 26H2.
- The option "Hold Windows on 26H2" keeps the system on 26H2; a PC on 25H2 gets the 26H2 update first (a small enablement update with one restart).
- Dates are from Microsoft's lifecycle page for Windows 11 Home and Pro.

## Before you start

- An administrator account, no restart pending, 2 GB free on the system drive, internet (the runtimes are downloaded from the vendors) and, on a laptop, the power cable. Setup's PC check looks at each of these before any change.
- Defender stays on: Setup does not need it switched off.

## Hardware

Domain OS has no hardware requirements of its own. Some changes depend on the hardware:

- Hardware-accelerated GPU scheduling needs a WDDM 2.7+ driver and a GPU that supports it (NVIDIA GTX 10 and newer, AMD RX 5000 and newer, Intel Arc); otherwise Windows ignores the value.
- Game Mode stays on: AMD's 3D V-Cache driver on Ryzen X3D processors with two CCDs uses it.
- The hardware options (no printer, no file sharing from this PC, no sensors / fingerprint / smart cards / location, no face sign-in, no fax and scan) are for PCs that do not have that hardware. All are off by default.

## Test first

It can be undone without reinstalling Windows, but try it in a virtual machine first if you can. Domain OS was measured on one gaming PC; real PCs differ.
