---
id: install
title: Install with AME Wizard
section: start
order: 30
summary: Clean Windows 11 Pro, the driver block before the first connection, then AME Wizard with Domain-OS-2.5.1.apbx, the options and a restart.
sources: [README.md, playbook/playbook.conf]
---
## Steps

1. Install a clean Windows 11 Pro, 25H2 or 26H2. **Before the first connection to the internet** run `extras/No-WU-Drivers.reg` from the repository: otherwise Windows Update installs its own drivers before Domain OS can forbid it. Then finish Windows Update and restart.
2. Download AME Wizard and `Domain-OS-2.5.1.apbx` (GitHub Releases). Check the file: `Get-FileHash .\Domain-OS-2.5.1.apbx` in PowerShell must match the SHA-256 on the website and in the release notes.
3. AME Wizard asks to switch off the four main toggles in Windows Security (real-time protection and the others) before it starts. Domain OS does not change Defender; the wizard only needs it quiet while it works.
4. Drag the `.apbx` into AME Wizard, choose the options, start.
5. Restart. "What's new in Domain OS" opens. **Switch the Windows Security toggles back on** (Windows Security > Virus & threat protection > Manage settings).
6. Drivers: Start > Domain OS > "First steps (drivers)". See [First steps](kb:start/first-steps).

AME Wizard says that the playbook is not verified: verification is issued by the AME team and this project does not have it.

Domain OS Setup, our own installer, is in testing; until it is released, AME Wizard is the way to install.

## The options

The texts are the ones AME Wizard shows.

| Option | Default | What it does |
|---|---|---|
| Install the Domain OS app and start it with Windows | on | Toolbox: game threads, profiles, cleanup; starts with Windows, stays in the tray. |
| Install Visual C++, DirectX runtime and 7-Zip | on | Runtimes games need, downloaded from the vendors. Needs internet. |
| Domain OS wallpapers (desktop slideshow + lock screen) | on | Desktop slideshow and a lock screen picture. |
| Hold Windows on 26H2 (no further feature updates) | on | No feature updates; security and cumulative updates come as usual. |
| No drivers from Windows Update | on | You install graphics, chipset and network drivers from the makers' sites. |
| Clean taskbar: only the Start button, no pins | on | Only the Start button, no pins. |
| Dark theme for Windows and apps | on | For Windows and apps. |
| Turn off all notifications | off | No app can show a notification. |
| Administrator rights without the UAC prompt | off | Administrator rights without the prompt; a real security cost. |
| Remove preinstalled apps (news, Teams, Copilot, ...) | on | News, Teams, Copilot and more. Store, Xbox and Edge stay. |
| Remove OneDrive | on | Cloud files stay online, local files stay in your folder. |
| Maximum: also Xbox app, Photos, Camera, Clock | off | Also the Xbox app, Photos, Camera, Clock and more. |
| Unused jobs off, Edge does not stay in the background | on | Data-collection jobs off; Edge does not stay in the background. |
| Switch off file indexing (file search gets slow) | off | File search gets slow. |
| No printer / No file sharing from this PC / No sensors, fingerprint, smart cards, location | off | Switch off services of hardware the PC does not have. |
| No face sign-in / No fax and scan | off | Remove the Windows components; Settings can add them back. |
| Domain OS power plan: Balanced, no USB and PCIe power saving | on | Balanced, no USB and PCIe power saving. |
| Switch off hibernation and Fast Startup | off | Hibernation and Fast Startup off. |
| Store apps do not run in the background | off | Their alarms and notifications will not come. |

Every change each option makes is listed in the [reference of changes](kb:reference/index) with the option it belongs to. The options chosen are recorded in `HKLM\SOFTWARE\Domain OS\Options`.

## If the install stops

The install stops at the first error in its own steps and writes the reason to `%ProgramData%\Domain OS\Logs\install.log` (a line with `FAILED`). The last step compares the PC with the list of every change; each difference is a line in `%ProgramData%\Domain OS\Logs\check.log` with the task file and line that sets it. The state for Undo is saved before the first change and Undo Domain OS is installed right after, so a stopped install can always be undone from Start > Domain OS. The one exception: a failed download of the runtimes only goes to `runtimes.log` (Start > Domain OS > Install runtimes tries again).
