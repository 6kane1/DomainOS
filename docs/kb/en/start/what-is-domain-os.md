---
id: what-is-domain-os
title: What Domain OS is
section: start
order: 10
summary: A short, documented list of changes that prepares Windows 11 Pro for games; installed, checked, updated and undone with Domain OS Setup.
sources: [README.md, playbook/playbook.conf, setup/src/setup.cpp]
---
## In one paragraph

Domain OS prepares **Windows 11 Pro, 25H2 and 26H2 (builds 26200 and 26300)**, for games. It is a short list of changes to an installed Windows: settings, services, scheduled tasks and preinstalled apps. Each change names the registry key, service or setting it touches and the reason for it; the full list is the [reference of changes](kb:reference/index). It is installed, checked, updated and undone with one program, **Domain OS Setup** (`DomainOS-Setup.exe`). After the install, Start > Domain OS holds **Domain OS Setup** and **Domain OS Toolbox**.

## What it does

- Removes preinstalled apps that advertise or start in the background (an option); always removes Copilot, Microsoft 365 Copilot and AI Hub and switches off the AI functions of Windows and Edge, diagnostic uploads beyond the required level, advertising and suggestions.
- Switches off scheduled jobs and services that do nothing useful on a gaming PC; services of hardware the PC does not have only by your choice.
- Holds Windows on 26H2 and keeps drivers out of Windows Update (two options); security updates always stay on.
- Sets a few gaming defaults with a documented effect: captures and Game Bar off, Game Mode on, pointer acceleration off, hardware-accelerated GPU scheduling on, `Win32PrioritySeparation` = 0x26.
- Installs the Domain OS app (Toolbox), the runtimes games need, wallpapers and its own power plan (options).

## What it does not do

- It does not touch Microsoft Defender, SmartScreen, Secure Boot, TPM, VBS, memory integrity or kernel mitigations: anti-cheats check them. Setup installs with Defender on.
- It does not switch off security or quality updates, the Microsoft Store, Edge, WebView2 or the Xbox services games sign in through.
- SysMain stays on in every case. Game Bar's overlay is off, the app stays installed.
- It does not raise average FPS by itself. What you get is fewer background processes, no advertising, no forced restarts, and a system that is set up the same way every time.

## How it stays safe

- Before any change Setup copies itself to `Program Files\Domain OS\Setup`, and the current state of everything the playbook may touch is saved; if either fails, nothing is changed. See [Undo](kb:start/undo).
- The last step of every install compares the PC with the list of every change and stops with an error on any difference. See [Check results](kb:check/index).
- No loose scripts stay on the PC: Setup unpacks Check, Undo and the driver guide for the run and deletes them when its window closes. The one exception is `Program Files\Domain OS\DomainOS-Menu.ps1` for the right-click menu.
- Every option can be changed later: untick it in Setup and press Apply; that update puts back what it changed (removed apps excepted).

## Where to go next

- [Which PC it is for](kb:start/requirements)
- [Install with Domain OS Setup](kb:start/install)
- [First steps after the install](kb:start/first-steps)
