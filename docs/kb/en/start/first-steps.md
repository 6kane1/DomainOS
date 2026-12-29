---
id: first-steps
title: First steps after the install
section: start
order: 40
summary: Restart, install the drivers from the makers' sites with the driver guide, and read the check in Domain OS Setup.
sources: [README.md, setup/src/setup.cpp, playbook/Executables/Check-DomainOS.ps1, playbook/Executables/Guide/New-DriverGuide.ps1]
---
## 1. Restart

Choose **Restart**, not Shut down: with Fast Startup on, Shut down keeps the old drivers and kernel settings, only a restart starts Windows anew.

After the restart Domain OS Setup opens once by itself: it runs the clean-up of removed apps for this account and the quick check. Defender was on the whole time; nothing needs to be switched back on.

## 2. Drivers

With the option "No drivers from Windows Update" (on by default) Windows Update no longer installs or replaces drivers. The **Drivers guide** button in Setup's Check section opens a page built for your PC (with your account's normal rights): which drivers to install, in which order, with links to the official pages, and how to install an NVIDIA driver without extras. It also checks the monitor's refresh rate and whether the memory runs at its rated speed. **What's new** next to it shows the notes of this version.

## 3. Read the check

The Check section of Domain OS Setup shows PASS, INFO, SKIP, WARN or FAIL by area and saves the full report on the desktop (`Domain OS check <date>.txt`). **Check** runs the quick check; **Full** adds DISM and sfc in read-only mode (they repair nothing) and can take several minutes. Each WARN and FAIL has a page in [Check results](kb:check/index). A FAIL in the Domain OS part usually means another program or a Windows update changed something; installing Domain OS again puts it right (`& "C:\Program Files\Domain OS\Setup\DomainOS-Setup.exe" --silent` installs again with the options of this PC). Your own choices (theme, taskbar buttons, notifications, mouse, the UAC slider, the power plan) are INFO, not failures.

## 4. Toolbox

With the Toolbox option, Domain OS Toolbox starts with Windows and stays in the tray. CS2 has a factory profile in **Game threads**; other games get the rules you add yourself. See [Toolbox tools](kb:toolbox/index).

## 5. After a Windows update

At sign-in Setup compares the Windows build (with its update number) with the one Domain OS was installed on. After a Windows update it opens with **Install again** and the same options, so the update cannot leave Domain OS half applied. **Not now** keeps it quiet for that build.

## 6. What to leave alone

- SysMain stays on; the check warns if another tool switches it off.
- Game Bar stays off; Game Mode stays on.
- Interrupts are placed by you, by hand, only if a measurement shows a reason. See [Interrupts by hand](kb:guides/interrupts-by-hand).
- If you want to measure, record first and analyse later: [Measure it yourself](kb:guides/measure-yourself).

## When you ask for help

Press **Archive** in Setup's Check section and send the zip it puts on the desktop: the newest check report, the Domain OS logs (`install.log`, `setup.log` and the others), the chosen options, drivers and running processes, with the user name, PC name and account SID replaced.
