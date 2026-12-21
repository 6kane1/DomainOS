---
id: autostart
title: Autostart
section: toolbox
area: system
order: 20
summary: The programs Windows starts at logon from the Run keys; switch an entry off like Task Manager does, or delete it with a kept copy.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/system/startup.rs, toolbox/core/src/ffi/pages/opt.rs]
---
## What it does

Lists the entries of the Run key of this user and of the 64-bit and 32-bit Run keys of all users. For each entry:

- the switch works like the one in Task Manager: the entry stays, Windows just does not start it;
- the bin icon deletes the entry; a deleted entry is kept and shown under **Deleted here**, where **Bring back** restores it exactly as it was.

Entries of Windows, security software, anti-cheats and of Toolbox itself are shown but locked (Toolbox's own autostart is switched in Parameters).

## What it writes

- Switch: `Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run` (or `Run32` for 32-bit HKLM entries) in HKCU or HKLM, a 12-byte value with the first byte 02 (on) or 03 (off), the same flag Task Manager writes.
- Delete: the value is removed from `Software\Microsoft\Windows\CurrentVersion\Run` (HKCU or HKLM) or `SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run`, after it was written to `%ProgramData%\Domain OS Toolbox\startup-removed.json`.

## How to put it back

- Switch the entry on again.
- **Bring back** under Deleted here restores a deleted entry.
- Factory reset in Parameters brings back every entry deleted here. It does not switch on entries you switched off; switch them on in this tool or in Task Manager.

## When you do not need it

When nothing unwanted starts at logon. Task Manager's Startup apps page does the same switch.
