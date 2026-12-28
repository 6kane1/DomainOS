---
id: "index"
title: "Versions"
section: "versions"
order: 0
summary: "History of changes of the playbook, Setup and Toolbox, by version."
sources: ["CHANGELOG.md"]
generated: true
---

What earlier versions did and when it changed. The current behaviour is in the reference of changes.

| Version | Part | In short |
|---|---|---|
| [28.12.2026](kb:versions/setup-2-0-4) | Domain OS Setup | Restart, not Shut down. |
| [25.12.2026](kb:versions/setup-2-0-3) | Domain OS Setup | The window always names the Domain OS version. |
| [24.12.2026](kb:versions/setup-2-0-2) | Domain OS Setup | First public version of the new Setup. |
| [21.12.2026](kb:versions/setup-2-0-1) | Domain OS Setup | New window. |
| [17.12.2026](kb:versions/setup-2-0-0) | Domain OS Setup | Domain OS comes as packages. |
| [28.12.2026](kb:versions/playbook-2-5-18) | Changes of Windows | Check, graphics card: a live dump is named by the stop code in its header (0x141 a part of the card was reset, 0x117 the whole card); a report asked for with a key and a monitor without a picture (0x1A8) no longer cou... |
| [25.12.2026](kb:versions/playbook-2-5-17) | Changes of Windows | Check, "Hardware and stability", four read-only checks more: live kernel dumps (a driver hung and was restarted without a blue screen), drive errors and resets (disk 7 / 11 / 51 / 153, storage driver 129, Ntfs 55 / 98... |
| [24.12.2026](kb:versions/playbook-2-5-16) | Changes of Windows | AI and Copilot out, always: the apps Copilot, Microsoft 365 Copilot (Microsoft.MicrosoftOfficeHub) and AI Hub are removed whatever the options (before: only with "Remove preinstalled apps"). |
| [15.12.2026](kb:versions/playbook-2-5-2) | Changes of Windows | Domain OS Setup is the only way to install, check, update and undo. |
| [2.5.1](kb:versions/playbook-2-5-1) | Playbook | Quick Assist is removed always, whatever the options; Undo lists it for the Store. |
| [2.4.17](kb:versions/playbook-2-4-17) | Playbook | Keep after updates: a task (\Domain OS\Keep after updates, as SYSTEM, at every start) writes the 5 Cross Device Resume values again after Windows updates remove the switch. |
| [2.4.16](kb:versions/playbook-2-4-16) | Playbook | Win32PrioritySeparation = 0x26 (the owner's decision of 09.12.2026). |
| [2.3.5](kb:versions/playbook-2-3-5) | Playbook | The driver guide no longer opens by itself after the install; only "What's new" did. |
| [2.3.2](kb:versions/playbook-2-3-2) | Playbook | The playbook ships the native Toolbox (one exe of about 8 MB, no runtime to install; settings and data of the earlier Toolbox are kept). |
| [2.3.0](kb:versions/playbook-2-3-0) | Playbook | The Microsoft Store stays even with the "Maximum" option. |
| [2.2.4](kb:versions/playbook-2-2-4) | Playbook | Domain-OS-<version>.apbx is built by .github/workflows/apbx-build.yml on GitHub's machines and attested. |
| [2.1.9](kb:versions/playbook-2-1-9) | Playbook | Administrator rights without the UAC prompt is off by default. |
| [2.1.1](kb:versions/playbook-2-1-1) | Playbook | Notifications off is off by default. |
| [2.1.0](kb:versions/playbook-2-1-0) | Playbook | Windows 11 25H2 and 26H2. |
| [2.0](kb:versions/playbook-2-0) | Playbook | The rule since then: Defender, SmartScreen, VBS / memory integrity, TPM and Secure Boot are not touched, by the playbook or by Toolbox. |
| [1.6.8](kb:versions/playbook-1-6-8) | Playbook | Game Bar off (the app stays) and Xbox mode off. |
| [1.6.2](kb:versions/playbook-1-6-2) | Playbook | 1.5.7-1.6.0 turned the hypervisor start off when virtualization was off in the BIOS (if virtualization was switched on later, memory integrity and VBS would silently not start). |
| [1.6.0](kb:versions/playbook-1-6-0) | Playbook | 1.5.0-1.6.0 switched off more services (diagnostics, sync, small drivers, printing, Bluetooth, the basic services, the restart policy); installing 1.6.0 or later puts all of those back to what they were before the fir... |
| [1.5.9](kb:versions/playbook-1-5-9) | Playbook | Up to 1.5.8 the playbook switched off diagnostic services, sync and background services and small system drivers; printing and Bluetooth could be switched off with optional ticks. |
| [1.17.0](kb:versions/toolbox-1-17-0) | Toolbox | Toolbox is a native program: a Rust core and a C++20 window with Dear ImGui and DirectX 11 in one static exe. |
| [1.15.0](kb:versions/toolbox-1-15-0) | Toolbox | Toolbox is built on GitHub's machines by .github/workflows/toolbox-build.yml, and every exe gets a signed build-provenance attestation. |
| [1.12.0](kb:versions/toolbox-1-12-0) | Toolbox | Toolbox 1.6-1.11 had optional "test mode" switches that traded protection for speed: memory integrity / VBS / hypervisor off, Spectre and Meltdown workarounds off, exploit-protection defaults off, Defender and SmartSc... |
