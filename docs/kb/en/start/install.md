---
id: install
title: Install with Domain OS Setup
section: start
order: 30
summary: "Clean Windows 11 Pro, the driver block before the first connection, then DomainOS-Setup.exe: the PC check, the options, Install and a restart."
sources: [README.md, playbook/playbook.conf, setup/src/setup.cpp]
---
## Steps

1. Install a clean Windows 11 Pro, 25H2 or 26H2. **Before the first connection to the internet** run `extras/No-WU-Drivers.reg` from the repository: otherwise Windows Update installs its own drivers before Domain OS can forbid it. Then finish Windows Update and restart.
2. Download `DomainOS-Setup.exe` (GitHub Releases). Check the file: `Get-FileHash .\DomainOS-Setup.exe` in PowerShell must match the SHA-256 in the release notes.
3. Run it. It asks for administrator rights; Defender stays on. The window follows the Windows display language (Russian or English) and shows in the title bar which Domain OS it installs.
4. Setup checks the PC: Windows 11 Pro 25H2 / 26H2, administrator, no restart pending, disk space, internet, power, an earlier Domain OS. The check changes nothing; a STOP line names what to fix.
5. Choose the options: one question per card, the round **i** shows what an option changes. The usual set is ticked, so you can go straight to the summary. Press **Install**. If the signed list on the site has a newer Domain OS than the one inside the file, Setup downloads that package and installs it. While it runs the PC does not go to sleep and Windows asks before a restart.
6. Restart: **Restart**, not Shut down. Setup opens once by itself, runs the app clean-up for this account and the quick check. Drivers: the **Drivers guide** button in the Check section. See [First steps](kb:start/first-steps).

Later, Start > Domain OS > **Domain OS Setup** changes the options, checks, updates and undoes Domain OS. Its four tabs are Options, Check, Update and Undo.

## Without the window

`.\DomainOS-Setup.exe --silent --options default|all|a,b,c` runs the same checks and the same install without the window (no `--options`: the earlier choice of this PC, else the defaults; the names are the option names below). Run it from an administrator PowerShell in the folder of the downloaded file; on a PC with Domain OS use the installed copy, `& "C:\Program Files\Domain OS\Setup\DomainOS-Setup.exe"`. Exit code: 0 installed (restart Windows), 1 the install stopped (`%ProgramData%\Domain OS\Logs\setup.log`), 2 a check says no, 3 a bad argument or a damaged file, 4 `--channel` could not read the list or load the package.

Without the window Setup installs the Domain OS inside the file; `--channel stable` takes the newest package of the stable channel.

## The options

The titles are the ones Setup shows.

| Option | Name | Default | What it does |
|---|---|---|---|
| Toolbox | `install-scheduler` | on | Toolbox: game threads, profiles, cleanup; starts with Windows, stays in the tray. |
| Visual C++, DirectX and 7-Zip | `install-runtimes` | on | Runtimes games need, downloaded from the vendors. Needs internet. |
| Domain OS wallpapers | `wallpaper` | on | Desktop slideshow and a lock screen picture. |
| Hold Windows on 26H2 | `updates-no-feature` | on | No feature updates; security and cumulative updates come as usual. |
| No drivers from Windows Update | `updates-no-drivers` | on | You install graphics, chipset and network drivers from the makers' sites. |
| Clean taskbar | `taskbar-clean` | on | No search, widgets, task view or pinned icons. |
| Dark theme | `ui-dark` | on | For Windows and apps. |
| Turn off all notifications | `ui-no-notifications` | off | No app can show a notification. |
| No UAC prompt | `uac-no-prompt` | off | Administrator rights without the prompt; a real security cost. |
| Remove preinstalled apps | `apps-basic` | on | News, Teams, Outlook and more. Store, Xbox and Edge stay. Copilot, Microsoft 365 Copilot and AI Hub are removed with or without this option. |
| Remove OneDrive | `apps-onedrive` | on | Cloud files stay online, local files stay in your folder. |
| Remove the most | `apps-max` | off | Also the Xbox app (PC Game Pass needs it), Photos, Camera, Clock and more. |
| Unused background jobs | `svc-basic` | on | Data-collection jobs off; Edge does not stay in the background. |
| Switch off file indexing | `svc-search` | off | File search gets slow. |
| No printer / No file sharing from this PC / No sensors, fingerprint, smart cards | `svc-no-printer`, `svc-no-sharing`, `svc-no-sensors` | off | Switch off services of hardware the PC does not have. |
| No face sign-in / No fax and scan | `cap-no-face`, `cap-no-fax` | off | Remove the Windows components; Settings can add them back. |
| Domain OS power plan | `power-plan` | on | Balanced, no USB and PCIe power saving. |
| Switch off hibernation | `hibernate-off` | off | Hibernation and Fast Startup off. |
| Store apps stay out of the background | `bg-apps` | off | Their alarms and notifications will not come. |

Every change each option makes is listed in the [reference of changes](kb:reference/index) with the option it belongs to. The options chosen are recorded in `HKLM\SOFTWARE\Domain OS\Options`.

## If the install stops

Before any change Setup copies itself to `Program Files\Domain OS\Setup\DomainOS-Setup.exe`; if the copy fails, nothing is changed. The install stops at the first error in its own steps and writes the reason to `%ProgramData%\Domain OS\Logs\install.log` (a line with `FAILED`); Setup's own log is `setup.log` in the same folder. The last step compares the PC with the list of every change; each difference is a line in `%ProgramData%\Domain OS\Logs\check.log` with the task file and line that sets it. The state for Undo is saved before the first change, so a stopped install can always be undone: Start > Domain OS > Domain OS Setup, Undo section. The one exception: a failed download of the runtimes only goes to `runtimes.log` (`DomainOS-Setup.exe --silent` installs again and tries the downloads again).
