---
id: undo
title: Undo Domain OS
section: start
order: 60
summary: Domain OS Setup, Undo section, puts back the state saved before the first change and removes everything Domain OS added; removed apps come from the Store.
sources: [README.md, setup/src/setup.cpp, playbook/Executables/Undo-DomainOS.ps1]
---
## How

Start > Domain OS > **Domain OS Setup**, Undo section. It lists what comes back; tick the confirmation and press **Put Windows back**. It puts the saved state back and writes a log. Then restart.

Without the window: `& "C:\Program Files\Domain OS\Setup\DomainOS-Setup.exe" --silent --undo` in an administrator PowerShell. Exit code: 0 complete, 1 not complete, 2 nothing saved.

To see what Undo would do without changing anything, run the check (Setup, Check section): it includes a dry run of Undo (`-WhatIf`).

## Why it works

- Domain OS changes settings; it does not cut components out of Windows. The two optional components of the hardware options are removed with Windows' own command and installed again by Undo.
- Before any change Domain OS Setup copies itself to `Program Files\Domain OS\Setup\DomainOS-Setup.exe` (writable by administrators only; if the copy fails, nothing is changed). Undo is part of Setup, so the way back is on the PC even if an install stops part-way.
- Before the first change the state of every registry value, service and scheduled task the playbook may touch is saved to `%ProgramData%\Domain OS\Undo\state.json`, plus `state.original.json`, a copy of the original that is written once and never changed. If the state cannot be saved, the install stops before any change.
- The saved state is protected: `%ProgramData%\Domain OS` can be changed only by administrators, and Undo uses a saved file only if a trusted owner wrote it.

## What comes back

Registry values, service start types, scheduled tasks, hibernation, OneDrive, the power plan, taskbar and Start pins, wallpapers and the lock screen (Windows Spotlight, unless it was off before), and the record of the chosen options is deleted. Everything Domain OS added is removed: Toolbox (its own full reset runs first), its autostart task and shortcuts, the Domain OS Setup task, the right-click menu entries and `DomainOS-Menu.ps1`, the Weekly upkeep and Keep after updates tasks, the wallpapers, and after a complete Undo the Domain OS folders (Setup's copy in Program Files too), the Start menu folder and the tasks. Undo runs from Program Files, so the folders are deleted right after it closes by a one-shot SYSTEM task, **Domain OS cleanup after Undo**.

## What does not come back automatically

- **Removed apps**: Undo lists them and reinstalls the Microsoft Store if it was removed; install the ones you want from the Store (Quick Assist too).
- **Removed Windows components** (no face sign-in, no fax and scan) need Windows Update; without it add them in Settings > System > Optional features.
- OneDrive for accounts created later, Windows Update's to-do entries for Dev Home and the new Outlook, the installed runtimes, and the per-user settings of other accounts (Undo covers the account that runs it).
- The two values of `No-WU-Drivers.reg`, if you ran it before the install: they count as your own. How to let Windows Update deliver drivers again: [Update and change options](kb:start/update).

## If something fails

The log names what could not be put back; the saved state, Domain OS Setup in Program Files and the Start menu folder are kept, and you run Undo again after the restart. The log is saved on your desktop: **Domain OS undo log.txt**. Undo knows every version ever published; a saved item it does not know is not written and Undo counts as not finished, keeping the state.
