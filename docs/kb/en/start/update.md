---
id: update
title: Update and change options
section: start
order: 50
summary: Updates come through the Update section of Domain OS Setup (signed lists, SHA-256); options change in the Setup section with Apply; after a Windows update Setup offers Install again.
sources: [README.md, setup/src/setup.cpp]
---
## A newer Domain OS

Start > Domain OS > **Domain OS Setup**, Update section. It reads the signed list of stable builds (ECDSA P-256); with a tester key also the sealed list of test builds. Nothing is installed without a click. The new `DomainOS-Setup.exe` is downloaded, used only when its SHA-256 matches the signed list, and then installs itself **over** the installed version with your options: the original state is kept, and whatever the newer version touches in addition is added to it, so one Undo still returns everything.

A newer `DomainOS-Setup.exe` downloaded by hand does the same: run it, and its Setup section offers **Update** with the options of this PC.

**Tester key.** The key is the same setting as Toolbox's (`HKCU\Software\DomainScheduler`, `TesterKey` / `TestBuilds`): a key saved in one works in the other. It can be typed in the Update section; **Test off** keeps the key and offers only stable builds.

Toolbox updates itself from its own signed list.

## What an update puts back

Settings of an earlier version that the new one no longer makes, and everything an option had changed that you ticked last time and not now: services (file indexing, printing, file sharing and the others), the 26H2 hold, drivers from Windows Update, notifications, dark theme, the administrator prompt, hibernation, the power plan, the wallpapers, the taskbar pins, removed Windows components. A value you changed yourself since stays as you set it.

Not put back: removed apps and OneDrive (get them from the Store or microsoft.com), the runtimes and Toolbox (they stay installed). Something Windows refused is named in `install.log` (`NOT PUT BACK`) and tried again by the next install and by Undo.

An update over 2.5.11 or older also removes `Program Files\Domain OS\Tools` and `\Guide`, the old Start menu shortcuts and the one-time pages: Domain OS keeps no loose scripts except `Program Files\Domain OS\DomainOS-Menu.ps1`.

## Change options

Domain OS Setup, Setup section: it shows the current options. Tick or untick, then **Apply** (**Revert** goes back to what is applied). Unticking an option puts back what it changed (removed apps excepted). The options of the last install are recorded in `HKLM\SOFTWARE\Domain OS\Options`.

To give Windows Update back its defaults, untick "Hold Windows on 26H2" and "No drivers from Windows Update" and Apply.

Without the window: `DomainOS-Setup.exe --silent --options a,b,c` (or `default`, `all`) installs with exactly these options.

## After a Windows update

At sign-in Setup compares the Windows build (with its update number) with the one Domain OS was installed on. After a Windows update it opens with **Install again** and the same options, so the update cannot leave Domain OS half applied; **Not now** keeps it quiet for that build. If a Windows update changed a setting of the playbook later, the check shows it and installing again puts it right (`DomainOS-Setup.exe --silent` installs again with the options of this PC). The five Cross Device Resume values are written again at every start by the task `\Domain OS\Keep after updates`.

## The 26H2 hold ends

26H2 gets security updates until October 2028. Before then, install a newer Domain OS (it moves the hold) or untick "Hold Windows on 26H2" in Setup and Apply. From April 2028 the check warns about it.
