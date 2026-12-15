---
id: first-steps
title: First steps after the install
section: start
order: 40
summary: Restart, switch Windows Security back on, install the drivers from the makers' sites with the driver guide, and run Check Domain OS.
sources: [README.md, playbook/Executables/Install-DomainOS.ps1, playbook/Executables/Check-DomainOS.ps1, playbook/Executables/Guide/guide.html]
---
## 1. Restart

After the restart "What's new in Domain OS" opens once; at the same sign-in the clean-up of removed apps runs once more for this account. Switch the four Windows Security toggles back on (Windows Security > Virus & threat protection > Manage settings) if AME Wizard asked you to switch them off.

## 2. Drivers

With the option "No drivers from Windows Update" (on by default) Windows Update no longer installs or replaces drivers. Start > Domain OS > **"First steps (drivers)"** opens a page built for your PC (with your account's normal rights): which drivers to install, in which order, with links to the official pages, and how to install an NVIDIA driver without extras. It also checks the monitor's refresh rate and whether the memory runs at its rated speed.

## 3. Run the check

Start > Domain OS > **Check Domain OS** asks for administrator rights, shows PASS, INFO, SKIP, WARN or FAIL on screen and saves the full report on the desktop (`Domain OS check <date>.txt`). The full run includes DISM and sfc and can take several minutes. Each WARN and FAIL has a page in [Check results](kb:check/index). A FAIL in the Domain OS part usually means another program or a Windows update changed something; applying the playbook again puts it right. Your own choices (theme, taskbar buttons, notifications, mouse, the UAC slider, the power plan) are INFO, not failures.

## 4. Toolbox

With the app option, Domain OS Toolbox starts with Windows and stays in the tray. CS2 has a factory profile in **Game threads**; other games get the rules you add yourself. See [Toolbox tools](kb:toolbox/index).

## 5. What to leave alone

- SysMain stays on; the check warns if another tool switches it off.
- Game Bar stays off; Game Mode stays on.
- Interrupts are placed by you, by hand, only if a measurement shows a reason. See [Interrupts by hand](kb:guides/interrupts-by-hand).
- If you want to measure, record first and analyse later: [Measure it yourself](kb:guides/measure-yourself).

## When you ask for help

Send the report Check Domain OS saved on the desktop (`Domain OS check <date>.txt`), and `%ProgramData%\Domain OS\Logs\install.log` if the install or an update stopped.
