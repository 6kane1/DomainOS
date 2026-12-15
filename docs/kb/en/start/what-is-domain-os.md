---
id: what-is-domain-os
title: What Domain OS is
section: start
order: 10
summary: A short, documented list of changes that prepares Windows 11 Pro for games; a playbook installed with AME Wizard, checked and undone from Start > Domain OS.
sources: [README.md, playbook/playbook.conf]
---
## In one paragraph

Domain OS prepares **Windows 11 Pro, 25H2 and 26H2 (builds 26200 and 26300)**, for games. It is a short list of changes to an installed Windows: settings, services, scheduled tasks and preinstalled apps. Each change names the registry key, service or setting it touches and the reason for it; the full list is the [reference of changes](kb:reference/index). It is a playbook for AME Wizard: version 2.5.1 with Toolbox 2.1.1 is installed with AME Wizard and `Domain-OS-2.5.1.apbx`, and Start > Domain OS holds **Check Domain OS** and **Undo Domain OS**. Domain OS Setup, our own installer, is in testing.

## What it does

- Removes preinstalled apps that advertise or start in the background (an option), switches off diagnostic uploads beyond the required level, advertising and suggestions.
- Switches off scheduled jobs and services that do nothing useful on a gaming PC; services of hardware the PC does not have only by your choice.
- Holds Windows on 26H2 and keeps drivers out of Windows Update (two options); security updates always stay on.
- Sets a few gaming defaults with a documented effect: captures and Game Bar off, Game Mode on, pointer acceleration off, hardware-accelerated GPU scheduling on, `Win32PrioritySeparation` = 0x26.
- Installs the Domain OS app (Toolbox), the runtimes games need, wallpapers and its own power plan (options).

## What it does not do

- It does not touch Microsoft Defender, SmartScreen, Secure Boot, TPM, VBS, memory integrity or kernel mitigations: anti-cheats check them.
- It does not switch off security or quality updates, the Microsoft Store, Edge, WebView2 or the Xbox services games sign in through.
- SysMain stays on in every case. Game Bar's overlay is off, the app stays installed.
- It does not raise average FPS by itself. What you get is fewer background processes, no advertising, no forced restarts, and a system that is set up the same way every time.

## How it stays safe

- Before the first change the current state of everything the playbook may touch is saved; if it cannot be saved, nothing is changed. See [Undo](kb:start/undo).
- The last step of every install compares the PC with the list of every change and stops with an error on any difference. See [Check results](kb:check/index).
- Every option can be changed later: apply the playbook again with AME Wizard with the option unticked, and that update puts back what it changed (removed apps excepted).

## Where to go next

- [Which PC it is for](kb:start/requirements)
- [Install with AME Wizard](kb:start/install)
- [First steps after the install](kb:start/first-steps)
