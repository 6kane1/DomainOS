<picture>
  <source media="(max-width: 640px)" srcset="docs/media/header-phone-en.svg">
  <img src="docs/media/header-en.svg" alt="Domain OS: Windows 11 Pro for games" width="100%">
</picture>

**English** · [Русский](README.ru.md) · [Website](https://domainos.dev/) · [All changes](https://domainos.dev/changes.html) · [Articles](https://domainos.dev/articles.html) · [Discord](https://discord.gg/wBGsV7WEpm)

Domain OS is a playbook for Windows 11 Pro. It switches off background work, telemetry and ads and sets a short list of game and power settings. **Domain OS Setup** installs it, checks it, updates it and undoes it.

### [Download Domain OS Setup](https://github.com/6kane1/DomainOS/releases/latest/download/DomainOS-Setup.exe)

Windows 11 Pro, 25H2 (26200) or 26H2 (26300). For people who understand what these changes do.

## Before and after

```diff
  HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl
- Win32PrioritySeparation = 2
+ Win32PrioritySeparation = 38

  HKLM\SOFTWARE\Policies\Microsoft\Windows\GameDVR
- AllowGameDVR = (not set)
+ AllowGameDVR = 0

  Service DiagTrack
- start type = automatic
+ start type = disabled

  Power plan, on mains power
- PCIe ASPM = moderate
+ PCIe ASPM = off
```

38 is 0x26: it spells out what 2 already means on client Windows and replaces a number left by another tweak. If the value was never changed, there is no difference. [Every change](https://domainos.dev/changes.html) has the same record: the value before and after, the reason, the check, the undo.

## What changes

- **Games.** Game DVR recording off, hardware GPU scheduling on, pointer acceleration off, automatic maintenance moved to a weekly task. Game Mode stays on.
- **Power.** A copy of Balanced without USB selective suspend and PCIe ASPM. Processor settings are not touched.
- **Services and background.** Telemetry, error reporting and inventory services off. File indexing and hibernation are separate options, off by default.
- **Privacy.** Diagnostic data at the lowest level Pro allows; no ads in Start, Settings, Edge and on the lock screen. AI functions of Windows and Edge are off.
- **Updates.** No drivers and no preview builds from Windows Update, an optional hold on 26H2. Security updates keep coming.
- **Apps.** Preinstalled apps removed (option). Copilot, Microsoft 365 Copilot, AI Hub and Quick Assist are always removed.

Not touched: Defender, firewall, SmartScreen, Secure Boot, TPM, memory integrity. SysMain, MPO and processor idle states stay on.

A playbook does not raise average FPS. Anti-cheat vendors have not confirmed compatibility with Domain OS; check the rules of your platform. [What was considered and left out](docs/REFERENCE.md#considered-and-left-out).

## Install

1. Install a clean Windows 11 Pro. Before the first connection to the internet run [`No-WU-Drivers.reg`](extras/No-WU-Drivers.reg), then finish Windows Update and restart.
2. Run [`DomainOS-Setup.exe`](https://github.com/6kane1/DomainOS/releases/latest/download/DomainOS-Setup.exe). Defender stays on. Setup checks the PC, shows the options and the values behind each of them, then installs.
3. Restart (not Shut down: with Fast Startup it keeps the old drivers). Setup opens once, finishes the app clean-up for the account and runs a quick check.

Do not add other tweaks on top. Step by step: [domainos.dev/install.html](https://domainos.dev/install.html).

## Check

The last step of an install compares the PC with [`expected.json`](playbook/Executables/expected.json), the list of every change generated from the task files. A FAIL stops the install and names the task file and the line. The Check section of Setup runs the same comparison at any time. It only reads and writes a PASS / WARN / FAIL report to the desktop.

## Undo

Before the first change Setup saves the state of every registry value, service and task it may touch. Undo writes that state back, restores the Start pins, the taskbar and the lock screen, and removes what Domain OS added. No reinstall of Windows. Removed apps are listed for you to install from the Store. [What does not come back](docs/REFERENCE.md#undo).

```powershell
& "C:\Program Files\Domain OS\Setup\DomainOS-Setup.exe" --silent --undo
```

## Toolbox

<picture>
  <source media="(max-width: 640px)" srcset="toolbox/docs/media/toolbox-rules-phone-en.png">
  <img src="toolbox/docs/media/toolbox-rules-en.png" alt="Domain OS Toolbox: the list of tools and the thread rules of the CS2 profile" width="100%">
</picture>

Domain OS Toolbox is installed together with Domain OS and runs only on it. While a game runs, it sets the priorities of the game's own threads by the rules of its profile and puts them back when the game closes. No driver, no injection; background programs are left alone. [Source and details](toolbox/README.md) · [Tools](https://domainos.dev/scheduler.html)

## Verify the download

The exe is built by [GitHub Actions](.github/workflows/setup-release.yml) and carries a build attestation:

```
gh attestation verify DomainOS-Setup.exe -R 6kane1/DomainOS
```

Before a merge a [Windows runner](.github/workflows/setup.yml) installs, updates and undoes Domain OS and compares the result with a snapshot. It is Windows Server, not a gaming PC: real PCs differ, so [report](https://github.com/6kane1/DomainOS/issues/new/choose) what breaks. Setup and Toolbox accept only update lists signed with ECDSA P-256 and files whose SHA-256 matches them.

## Repository

| Folder | Contents |
|---|---|
| [`playbook/`](playbook/Configuration/Tasks) | Task files and scripts: every value with a comment |
| [`setup/`](setup/README.md) | Domain OS Setup |
| [`toolbox/`](toolbox/README.md) | Toolbox: Rust core, C++20 window |
| [`tests/`](tests/README.md) | The test suite of the build and of GitHub |
| [`tools/`](tools/README.md) | Generators, signing, SBOM |
| [`docs/`](docs/kb/README.md) | Knowledge base, [reference](docs/REFERENCE.md), [roadmap](docs/ROADMAP.md) |

[Architecture](ARCHITECTURE.md) · [Threat model](THREATMODEL.md) · [Security policy](SECURITY.md) · [Changelog](CHANGELOG.md) · [Services](https://domainos.dev/support.html)

## Team and license

**6kane1**, author and developer. **Zero Unflesh (zero_wake)**, co-owner of Domain OS and owner of AerialOS.

[Domain OS License](LICENSE), all rights reserved. You may read the code and use the official releases free of charge for personal, non-commercial purposes on your own PCs. Copies, changed versions and resale need written permission from the author. Copies published under MIT before 18 November 2026 keep MIT.

Windows is a trademark of Microsoft; this project ships no part of Windows.
