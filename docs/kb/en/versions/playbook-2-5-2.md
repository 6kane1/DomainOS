---
id: "playbook-2-5-2"
title: "Changes of Windows (15.12.2026)"
section: "versions"
area: "playbook"
order: 50
summary: "Domain OS Setup is the only way to install, check, update and undo."
sources: ["CHANGELOG.md"]
generated: true
---

- **Domain OS Setup is the only way to install, check, update and undo.** Up to 2.5.1 Domain OS was installed with AME Wizard: you downloaded AME Wizard and `Domain-OS-<version>.apbx`, switched off the four main toggles in Windows Security (since 2.3.0 AME Wizard asked for that before it started; Domain OS did not change Defender, the wizard only needed it quiet while it worked) and switched them back on after the restart, dragged the `.apbx` into AME Wizard, chose the options and started. AME Wizard said that the playbook was not verified (verification is issued by the AME team; this project did not have it). After the restart "What's new in Domain OS" opened. Setup works with Defender on.
- **No loose scripts on the PC.** Up to 2.5.1 the install copied the scripts to `Program Files\Domain OS\Tools` and the driver guide to `Program Files\Domain OS\Guide`, wrote the list of what Undo may restore (`undo-allowlist.txt`) next to them and put six shortcuts into Start > Domain OS: "First steps (drivers)", "What's new in Domain OS", "Install runtimes", "Give Windows Update back its defaults", "Check Domain OS" and "Undo Domain OS". "Undo Domain OS" was installed right after the state was saved, before any change. What's new opened once at the next sign-in through a one-time task, and the clean-up of removed apps ran once more at the next sign-in from a `RunOnce` entry. Now Setup copies itself to `Program Files\Domain OS\Setup` before any change and carries Check, Undo, the driver guide and the rest itself. An update over 2.5.11 or older removes the Tools and Guide folders, the old shortcuts, the one-time tasks and the `RunOnce` entries.
- **"Give Windows Update back its defaults"** (`Restore-Updates.ps1`) is gone: untick the two Windows Update options in Setup and Apply.
- The right-click menu script `DomainOS-Menu.ps1` moved from `Program Files\Domain OS\Tools` to `Program Files\Domain OS`.
- Undo was a script in the Start menu that could be run by hand with `-WhatIf`; the dry run of Undo is now part of the check.
- `DomainOS-Setup.exe --silent --undo`.
