<p align="center"><img src="docs/media/banner.png" alt="Domain OS: Windows 11 Pro 25H2 / 26H2 for games. Setup, Check, Update, Undo" width="100%"></p>

<p align="center">
<a href="https://github.com/6kane1/DomainOS/actions/workflows/tests.yml"><img src="https://github.com/6kane1/DomainOS/actions/workflows/tests.yml/badge.svg?branch=main" alt="Tests"></a>
<a href="https://github.com/6kane1/DomainOS/releases/latest"><img src="https://img.shields.io/github/v/release/6kane1/DomainOS?label=release&amp;color=27272a&amp;labelColor=09090b" alt="Latest release"></a>
<a href="LICENSE"><img src="https://img.shields.io/badge/license-Domain%20OS%20License-27272a?labelColor=09090b" alt="License"></a>
</p>

<p align="center"><b>English</b> | <a href="README.ru.md">Русский</a></p>

<p align="center">
<a href="https://domainos.dev/">Website</a> ·
<a href="docs/kb/README.md">Knowledge base</a> ·
<a href="CHANGELOG.md">Changelog</a> ·
<a href="docs/ROADMAP.md">Roadmap</a> ·
<a href="SECURITY.md">Security</a> ·
<a href="https://discord.gg/wBGsV7WEpm">Discord</a>
</p>

# Domain OS

Domain OS prepares **Windows 11 Pro 25H2 and 26H2** (builds 26200, 26300) for games. It is installed, checked, updated and undone with one program, **Domain OS Setup** (`DomainOS-Setup.exe`). It installs Domain OS together with **Toolbox**; new Domain OS versions come to it as signed packages. On Home and other editions Setup's PC check says no, before any change.

<table>
<tr>
<td width="50%"><img src="docs/media/setup-options-en.png" alt="Domain OS Setup: the options before the install"></td>
<td width="50%"><img src="docs/media/setup-check-en.png" alt="Domain OS Setup: the Check section"></td>
</tr>
<tr>
<td>Domain OS Setup: the options</td>
<td>Domain OS Setup: the Check section</td>
</tr>
<tr>
<td width="50%"><img src="toolbox/docs/media/toolbox-en.png" alt="Domain OS Toolbox: the thread rules of CS2 open in the detail panel"></td>
<td width="50%"><img src="toolbox/docs/media/toolbox-list-en.png" alt="Domain OS Toolbox: the list of tools"></td>
</tr>
<tr>
<td>Toolbox: the thread rules of the CS2 profile</td>
<td>Toolbox: the list of tools</td>
</tr>
</table>

## Install in 3 steps

1. **Windows.** A clean Windows 11 Pro, 25H2 or 26H2. Before the first connection to the internet run `extras/No-WU-Drivers.reg`, then finish Windows Update and restart.
2. **Domain OS Setup.** Download `DomainOS-Setup.exe` from [Releases](https://github.com/6kane1/DomainOS/releases) and run it. Defender stays on. Setup checks the PC (the check changes nothing); choose the options and press **Install**.
3. **Restart.** Setup opens once by itself, runs the app clean-up for this account and the quick check. Drivers: the **Drivers guide** button in Setup's Check section.

Full steps: [How to use](#how-to-use).

## How it works

![Setup, Check, Update, Undo](docs/media/flow.png)

Domain OS Setup has four sections. Later it is in Start > Domain OS, next to Domain OS Toolbox.

| Section | What happens |
|---|---|
| **Setup** | The PC check, the options, **Install**. Setup copies itself to `Program Files\Domain OS\Setup` and saves the state of everything the playbook may touch before the first change; the last step checks every change. On a PC with Domain OS: change the options and **Apply**. |
| **Check** | Compares the PC with the list of every change, built from the task files. Reads only; PASS / WARN / FAIL by area, the report goes to the desktop. |
| **Update** | The channel, **Stable** or **Test** (Test needs a tester key). A new Domain OS comes as one package from the signed list of the channel (the test list is sealed); it is installed only when its size and SHA-256 match the list, with the options of last time. Setup itself (rare) updates the same way. From test back to stable: Setup offers the newest stable version even when its number is lower than the installed test one. |
| **Undo** | Puts the saved state back and removes what Domain OS added. No reinstall of Windows. |

After a Windows update (a new build or update number) Setup opens at the next sign-in and offers **Install again** with the same options.

## Why trust it

- **Every change is checked.** The last step of an install compares the PC with `expected.json`, generated from the task files at build time; any difference stops the install and names the task file and line. Setup's Check section runs the same comparison at any time. See [Checking](#checking).
- **Full undo.** The original state is saved before the first change, with a copy that is never changed, and Setup copies itself to Program Files before that, so the way back is on the PC even when an install stops part-way. Undo puts the state back and removes the files, tasks and entries Domain OS added. See [Undo](#undo).
- **Signed update lists.** Setup and Toolbox accept only a signed list (ECDSA P-256) and use a download only when its SHA-256 matches it.
- **Built and attested on GitHub's machines.** The released `DomainOS-Setup.exe` is built by `.github/workflows/setup-release.yml` with the attested Toolbox exe inside and gets a signed build-provenance attestation: `gh attestation verify DomainOS-Setup.exe -R 6kane1/DomainOS`. `.github/workflows/setup.yml` installs, updates and undoes every change on a Windows runner before it is merged. See [Build from source](#build-from-source).
- **The source is public.** Every registry value, service, task and app is in `playbook/Configuration/Tasks/*.yml` with a comment; the scripts, Setup and Toolbox are in this repository. [Architecture](ARCHITECTURE.md), [threat model](THREATMODEL.md), [tests](tests/README.md).
- **Security stays.** Defender, SmartScreen, Secure Boot, TPM, VBS, memory integrity and security updates are not touched, so anti-cheats keep working. Setup works with Defender on.
- **No loose scripts.** Setup unpacks Check, Undo and the driver guide for the run and deletes them when its window closes. The one script left on the PC is `Program Files\Domain OS\DomainOS-Menu.ps1` for the right-click menu.

## What it changes

- **Preinstalled apps** that advertise or run in the background are removed (option); Quick Assist always (install it again from the Microsoft Store if you need it).
- **Privacy and advertising:** diagnostic data at level 0, telemetry services and jobs off, no suggestions and ads in Start, Settings, the lock screen and Edge.
- **Windows Update:** no drivers from Windows Update, optional hold on 26H2, no preview builds, Delivery Optimization only from Microsoft. Security updates keep coming.
- **Gaming settings:** game capture and Game Bar overlay off, pointer acceleration off, hardware GPU scheduling on, `Win32PrioritySeparation` = 0x26, Game Mode stays on.
- **Power plan:** a copy of Balanced with four plugged-in settings changed (USB suspend, PCIe ASPM, display and disk timeouts).
- **Hardware this PC does not have** (five options, off by default): printer, file sharing, sensors, face sign-in, fax.

Average FPS does not go up because of a playbook. Every item with its registry key or service: [What Domain OS changes](#what-domain-os-changes) below and the reference section of the [knowledge base](docs/kb/README.md).

## Toolbox

**Domain OS Toolbox** (`DomainScheduler.exe`, about 8 MB, Rust core + C++20 window) is installed with Domain OS and runs only on it. While a game runs, **Game threads** sets the priorities of the game's own threads by the rules of its profile and puts them back when the game closes. The other tools (cores, graphics card overclock, NVIDIA driver settings, cleanup, power plan, autostart, journal with Put everything back) act only when you use them. It never lowers Windows or background programs. Source and details: [toolbox/README.md](toolbox/README.md).

## Support and services

- Questions and help: [Discord](https://discord.gg/wBGsV7WEpm). For a problem, press **Archive** in Setup's Check section and attach the zip it puts on the desktop (the check report and the Domain OS logs, with the user name, PC name and SID replaced).
- Bugs, measurements and ideas: [Issues](https://github.com/6kane1/DomainOS/issues/new/choose) (forms ask for what is needed).
- Security problems: privately, see [SECURITY.md](SECURITY.md).
- Help with a setup and paid services: [Support page](https://domainos.dev/support.html) on the website.

## Repository

| Folder | What is inside |
|---|---|
| [`setup/`](setup/README.md) | Domain OS Setup: the installer with the playbook inside, its window and build |
| [`playbook/`](ARCHITECTURE.md#1-playbook-playbook) | the task files (`Configuration/Tasks/*.yml`), the scripts (Check, Undo, the driver guide, `Run-Setup.ps1`) and `playbook.conf`; Setup carries this folder as it is, so it has no README of its own |
| [`toolbox/`](toolbox/README.md) | Domain OS Toolbox: Rust core, C++ window, tests |
| [`tools/`](tools/README.md) | build and release helpers: generators, SBOM, feed signing, knowledge base |
| [`tests/`](tests/README.md) | `run-all.py`, the test suite the build and GitHub run |
| [`extras/`](extras/README.md) | files used by hand before the install |
| [`docs/`](docs/ROADMAP.md) | roadmap, media, [knowledge base](docs/kb/README.md) |

## Details

The full description of the version in this source: every change, Undo, Check and the build. History of changes, including how Domain OS was installed before Setup: [CHANGELOG.md](CHANGELOG.md). **Guides on the website:** [CS2 stutters](https://domainos.dev/guide-cs2-stutter.html) · [1% low and 0.1% low](https://domainos.dev/guide-1-percent-low.html) · [DPC latency](https://domainos.dev/guide-dpc-latency.html)

> 24H2 is not supported: its security updates have ended. "Hold Windows on 26H2" keeps the system on 26H2 (supported until October 2028) — a PC on 25H2 gets the 26H2 update first.

**A short list of changes, each one explained and checkable.** Every value below names the registry key, service or setting it changes.

> **Before you start**
> - **It can be undone without reinstalling Windows** (see [Undo](#undo)). Removed apps are not reinstalled automatically: Undo lists them for you to install from the Microsoft Store (the Store itself comes back automatically if it was removed). Still, try it in a virtual machine first.
> - **Average FPS does not go up** because of a playbook. What you get is fewer background processes, no advertising, no forced restarts and a system that is set up the same way every time.
> - Domain OS is young. It is installed with Domain OS Setup. The playbook was checked on 26H2 build 26300.10248 and measured on one gaming PC; Setup passes the automatic checks and the install, update and undo run on a Windows runner, but it is new: real PCs differ, report what breaks.

### What stays untouched — on purpose

| Component | Why it stays |
|---|---|
| Microsoft Defender, SmartScreen, Windows Security | Removing them leaves the PC unprotected and breaks anti-cheats. |
| Secure Boot, TPM, VBS, memory integrity, kernel mitigations | FACEIT, Vanguard, EasyAntiCheat and BattlEye check them. |
| Security and quality updates, Defender definitions | A system without them is unsafe within weeks. |
| Xbox Identity Provider, Gaming Services, the Game Bar app | Games sign in and save through them. The Game Bar overlay is off, but the app is not removed. |
| Microsoft Store, App Installer (winget), Edge, WebView2 | Launchers and many programs need them. The Store stays even with the "Maximum" option. |
| Core Windows services | Only services with no use on a gaming PC are disabled, each one named and explained. Blind mass disabling breaks features. |

### Supported versions of Windows

| Version | Build | Security updates from Microsoft (Pro) |
|---|---|---|
| 26H2 | 26300 | until October 2028 |
| 25H2 | 26200 | until October 2027 |
| 24H2 | 26100 | ended in October 2026 — **not supported** |

Dates are from [Microsoft's lifecycle page](https://learn.microsoft.com/lifecycle/products/windows-11-home-and-pro). The playbook does not switch security updates off on any version. Domain OS Setup does not install on builds other than 26200 and 26300.

The playbook was run on 25H2 and 26H2, the last time on 26H2 build 26300.10248 (December 2026). On 25H2 Windows offers the 26H2 update: it is an ordinary update and does not break the playbook.

### What Domain OS changes

Every item can be found in `playbook/Configuration/Tasks/*.yml` with a comment next to it.

#### Preinstalled apps (option, on by default)
Removes apps that advertise or start in the background: Clipchamp, News, Weather, Bing search, Solitaire, Teams, new Outlook, Dev Home, Feedback Hub, Get Help, Power Automate, To Do, Films & TV, old Mail, Family, Phone Link, Widgets and sponsored stubs (Disney+, LinkedIn). Spotify is not removed (people install it on purpose; its Start advertising is gone with the clean Start pins). Windows is told not to install "suggested" apps silently, and its to-do entries that would bring Dev Home and Outlook back are removed. Kept: Tips, Cortana, Maps and Mobile devices (Cross Device, needed to use a phone with the PC).

- **Quick Assist** (always, whatever the options): the remote-help app (`MicrosoftCorporationII.QuickAssist`) is removed for every account and for new accounts, and kept from coming back with a feature update. Scammers use it to take over PCs. Undo lists it; if you need it, install Quick Assist again from the Microsoft Store.

- **OneDrive** (option, on): removed with its own uninstaller. Your files stay.
- **Maximum** (option, off): also the Xbox app, Photos, Camera, Sound Recorder, Clock, Sticky Notes. The Store stays. These are marked like the basic list, so a feature update does not bring them back.

#### Privacy and advertising
- Diagnostic data level 0 (`AllowTelemetry` = 0); the telemetry service and its helper are disabled.
- Scheduled data collection is disabled, including the compatibility appraiser, known for long disk and CPU bursts, and its second job `MareBackup`.
- The compatibility engine that old games rely on is not touched.
- All other documented diagnostic-data policies that work on Pro: no feedback prompts, no extra diagnostic logs or crash dumps collected, the diagnostic data choice in Settings is locked to the policy; CEIP, Steps Recorder, Windows Error Reporting and MRT infection reports off; no learning from typing and inking, no online speech recognition, no download of data collection settings (OneSettings); Edge optional diagnostic data off (Edge then shows "managed by your organization", as with any policy).
- Advertising ID, tailored experiences, feedback prompts and the activity feed are off.
- **AI and Copilot are out (always, since 2.5.16):** the apps Copilot, Microsoft 365 Copilot and AI Hub are removed (Undo lists them, they come from the Store); the AI service is off; by policy: Recall as a component, the AI models of Windows for apps, the AI buttons of Paint and Notepad, the Copilot button, and in Edge the Copilot entries, the local AI model, AI search and themes. Parts of Windows itself that only carry the name (system packages) are not cut out: that would break Windows updates.
- **Start has no "Recommended" section** (`HideRecommendedSection` = 1) and does not record which programs you start (`Start_TrackProgs` = 0). Recent files and the "most used" list go with them.
- Suggestions and advertising in Start, Settings, the lock screen and notifications are off, whatever the options (`ContentDeliveryManager`: content delivery, rotating lock screen and its tips, suggested content in Settings and Start).
- Windows Firewall stays on for the private and public networks; only its pop-up notifications are off.
- Cross Device Resume (continuing on the PC what you did on the phone) is off, with Windows' own feature switch. Windows updates can remove that switch, so a small task (\Domain OS\Keep after updates, as SYSTEM, at every start) writes the same 5 values again and nothing else; Undo removes it.
- Start menu search no longer sends what you type to Bing. The Widgets board is off.
- **More advertising off (always):** no online tips and advertising cards in Settings (`AllowOnlineTips` = 0), the Settings Home page with its Game Pass / Microsoft 365 cards hidden, Settings opens on System (`SettingsPageVisibility` = `hide:home`), no "search highlights" in Start search (`EnableDynamicContentInWSB` = 0), no account notifications in Start (`Start_AccountNotifications` = 0) and no OneDrive / Microsoft 365 advertising in Explorer (`ShowSyncProviderNotifications` = 0; both per user, written for every account and the default profile). Find my device is off (`AllowFindMyDevice` = 0; of no use on a desktop).
- **Edge extras off (always; Edge stays):** no first-run window, shopping assistant, recommendations or sidebar with Copilot (`HideFirstRunExperience` = 1, `EdgeShoppingAssistantEnabled`, `ShowRecommendationsEnabled`, `HubsSidebarEnabled` = 0), and Edge updates no longer put the desktop shortcut back (`EdgeUpdate\CreateDesktopShortcutDefault` = 0). Also no browsing data for personalised advertising and news, no collection of queries typed into other search engines, no offers and tips about Microsoft services (`PersonalizationReportingEnabled`, `Edge3PSerpTelemetryEnabled`, `SpotlightExperiencesAndRecommendationsEnabled` = 0).
- **Language list (always):** web sites do not get your list of languages from Windows (`HttpAcceptLanguageOptOut` = 1). A site may open in another language; the switch is in Settings, Privacy & security.
- **The telemetry service's trace session** (`WMI\Autologger\Diagtrack-Listener`, `Start` = 0): DiagTrack is disabled, so its boot-time session is not started either. Some builds refuse this key; then it is logged and Check only warns.

#### Services and background work
- **Basic set (option, on):** scheduled jobs of removed apps and of data collection (offline map updates, family safety, disk check proxy, SQM). Edge stays, but no longer keeps processes running after its window is closed. Services themselves are left as Windows sets them: Bluetooth, diagnostics, sync and the small system drivers are not touched (printing, file sharing, sensors and fax only with the hardware options below).
- **Your choice (options, off):** file indexing, hibernation with Fast Startup, background activity of Store apps. Each of these removes a function, so each is a separate tick.
- **Hardware this PC does not have (five options, all off by default).** Services are disabled through their start type (a running one is disabled first, then stopped); Undo puts every one back, and installing again without the tick gives the services back too.
  - `svc-no-printer` **No printer:** Print Spooler, PrintNotify and the per-user PrintWorkflowUserSvc. Printing stops completely, including **Microsoft Print to PDF**.
  - `svc-no-sharing` **No file sharing from this PC:** the Server service (LanmanServer). Other computers can no longer open this PC's shared folders and printers (port 445 closes); opening other computers' shares keeps working (LanmanWorkstation is not touched).
  - `svc-no-sensors` **No sensors, fingerprint, smart cards, location:** WalletService, SensorService, SensrSvc, SensorDataService, SCardSvr, ScDeviceEnum, MapsBroker, WbioSrvc and lfsvc. Breaks fingerprint readers and Windows Hello fingerprint, smart cards, automatic time zone by location, laptop auto-rotation and automatic brightness. Per-user services are set through their template; a build that refuses that only gets a WARN in Check.
  - `cap-no-face` **No face sign-in:** the Windows Hello face component (`Hello.Face.*`) is removed. Only for a PC without an infrared (Hello) camera.
  - `cap-no-fax` **No fax and scan:** the Fax service is disabled and the Windows Fax and Scan component (`Print.Fax.Scan`) removed. Some scanners scan only through it.
  The two components are removed with `Set-Capabilities.ps1`; a missing component is nothing to do and an error never stops the install (Check warns). Undo installs them again through Windows Update; without a connection add them in **Settings > System > Optional features > Add an optional feature**.
- **Telemetry services and jobs (always applied):** error reporting (WerSvc), compatibility assistant (PcaSvc), telemetry (DiagTrack), Windows AI components host (WSAIFabricSvc), the inventory collector (InventorySvc); the Distributed Link Tracking Client (TrkWks) is not touched; plus 14 scheduled telemetry jobs: device census, usage-data reporting, sustainability telemetry, startup-app scan, troubleshooting scans, disk and power diagnostics, WinSAT, error-report upload. Defragmentation/TRIM, registry backup, restore points, SysMain, time sync and Defender stay. What earlier versions switched off and this one does not is put back by an install or update (see [What an update puts back](#trying-a-version-going-back-installing-a-newer-one) and [CHANGELOG.md](CHANGELOG.md)).
- What this gives: fewer processes and less memory in use after start-up — you can see it in Task Manager. It does not raise FPS by itself.
- Never switched off: Defender, Windows Update, audio, network, input, Task Scheduler, WMI, the Xbox services, TPM and Secure Boot services, anti-cheat services.

#### Windows Update (two options, on by default)
- **Delivery Optimization only from Microsoft (always):** `DODownloadMode` = 0 in `HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization`. The PC no longer shares pieces of updates and apps with other PCs and keeps no cache for that (no inbound port 7680); Windows Update, the Store, Xbox / Game Pass and Defender download as before, directly from Microsoft.
- **No preview builds (always):** the policies `AllowBuildPreview` = 0 and `EnableExperimentation` = 0 in `HKLM\SOFTWARE\Policies\Microsoft\Windows\PreviewBuilds`: no Insider builds and no feature experiments.
- **Hold Windows on 26H2 (no further feature updates)**: `TargetReleaseVersion` = 26H2. On 26H2 nothing changes but the pin; on 25H2 this means one feature update to 26H2 (a small enablement update with one restart), then no further feature updates. **26H2 gets security updates until October 2028:** before then, apply a newer Domain OS version (it moves the pin) or untick this option in Domain OS Setup and Apply.
- **No drivers from Windows Update:** you install the makers' drivers; the driver guide (Domain OS Setup, Check section, "Drivers guide") shows which.

Security updates keep coming. To give Windows Update back its defaults, untick the two options in Domain OS Setup and Apply: the update puts the previous values back.

#### Gaming settings
- **Game capture off:** background recording (Game DVR) and recording by hand, plus the policy that forbids recording and broadcasting. Windows 11 ships with background recording off; if it was switched on, it cost GPU and disk time in every game — now it stays off until you allow recording again.
- **Pointer acceleration off.**
- **Sticky / Filter / Toggle Keys shortcuts off**, so five presses of Shift no longer throw a window over the game.
- **Game Bar off.** It does not open on Win+G or the controller's Xbox button, but the app stays installed and can be switched on in Settings > Gaming. Undo puts the previous values back.
- **Xbox mode off:** the full-screen Xbox experience (Settings > Gaming > Xbox mode) is not used as the home screen. The Xbox app itself stays. Undo puts the previous value back.
- **Game Mode stays on**, as Windows ships it: AMD's 3D V-Cache driver on Ryzen X3D with two CCDs uses it to keep games on the V-Cache CCD, and it keeps Windows Update from installing drivers or asking to restart during a game.
- **Hardware-accelerated GPU scheduling (HAGS), always on (not an option):** `HwSchMode` = 2 in `HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers`. The graphics card schedules its own work, which takes some CPU work and latency off frame submission. Needs a supported GPU and driver (NVIDIA GTX 10 and newer, AMD RX 5000 and newer, Intel Arc); otherwise Windows ignores it. Works after a restart; Undo puts the previous value back.
- **`Win32PrioritySeparation` = 0x26:** on Windows 11 24H2 and newer (checked in the kernel of 26300.10248) the time slice comes from each thread's QoS level: the game in front keeps its 31 ms slice, its threads get a lasting +2 priority while it is in front, background threads get shorter slices. 0x18 gives every thread a fixed 31 ms slice and no foreground boost. The difference shows only when background work shares the game's cores. Undo restores the previous value.

#### Interface
File extensions are shown and Explorer opens on "This PC". No effect on performance is claimed.

- **Clean taskbar** (option, on): every pinned program is unpinned and the search, Task view and Chat buttons are hidden, so only the Start button stays (plus programs while they run). The original pins are saved and Undo puts them back. Only the first install clears the taskbar: when a newer version is applied over an older one, the programs you pinned since stay pinned. Without this option search becomes an icon.
- **Start menu pins** (with "remove preinstalled apps"): the pinned list is rebuilt from installed programs — Settings, File Explorer, Edge, Domain OS Toolbox, and the Store, Xbox, Terminal and Notepad when present — so the tiles of removed apps (Copilot, Teams, Outlook, Solitaire, the "Other" folder) disappear. It uses the `ConfigureStartPins` policy with `applyOnce` (Windows 11 24H2 with KB5062660 and later): Start replaces its pinned list at the next sign-in and never again, so pins can be changed as usual. On older builds a one-time task removes the policy after it was applied. First install only; Undo puts the original Start pins back.

- **Right-click menu:** the full menu opens at once, without "Show more options". Extra entries for the installing account, added by every install: files get **SHA-256 checksum** (copied to the clipboard) and **Unblock** (removes the "downloaded from the internet" mark); folders get **Terminal here as administrator** and **Show or hide hidden files**; the desktop gets a **Domain OS** submenu (restart Explorer, close programs Windows marks "Not responding", open Toolbox). The entries run `DomainOS-Menu.ps1` in `Program Files\Domain OS` (writable by administrators only), the one script Domain OS keeps on the PC. Nothing deletes files; no console window opens. Undo removes every entry and the script.
- **Dark theme** (option, on): for Windows and for apps.
- **Notifications off** (option, off by default): the main switch in Settings → System → Notifications. No pop-ups or sounds over a game. Defender keeps working; its state is visible in Windows Security. Switch notifications back on in Settings at any time.
- **Administrator rights without the UAC prompt** (option, off by default): your account was already an administrator; now a program that asks for administrator rights gets them without the "Do you want to allow this app to make changes?" window. UAC itself stays on, so Store apps, Xbox and anti-cheats keep working. The price: any program you start that asks for rights gets them silently, so run only what you trust. It is off by default: tick it only if you want the convenience; Undo brings the prompt back. Without the tick Domain OS leaves the prompt as it is, and puts right a value an earlier Domain OS version set (`ConsentPromptBehaviorAdmin` = 3, "ask for the password or PIN every time", or 0 from an earlier tick; see [CHANGELOG.md](CHANGELOG.md)). Such a value becomes the stricter setting you had before Domain OS, or else the Windows default, Yes / No (5). A stricter value or a 0 that Domain OS is not known to have set stays, is written to `install.log` and shown by the check. `PromptOnSecureDesktop` is never touched.

#### Power plan (option, on)
**Domain OS** — a fresh copy of Windows' Balanced plan with four plugged-in settings changed and nothing else. Processor settings, core parking and boost stay exactly as in Windows' own Balanced plan (the values are Microsoft's); on battery a laptop behaves as with Balanced.

| Setting | Value | What it does |
|---|---|---|
| USB selective suspend | off | USB hubs, mouse, keyboard, headset and USB audio never go to sleep. |
| PCI Express link state power management (ASPM) | off | Graphics card, NVMe and network card stay fully awake on their PCIe link. |
| Turn off display after | never | A convenience (no dark screen in long loading screens or while watching), not a performance setting. On an OLED monitor you may want a timeout: Settings → System → Power. |
| Turn off hard disk after | never | |

The plan that was active before is remembered; Undo makes it active again and deletes this one.

#### Tools
- **Domain OS Toolbox** (`DomainScheduler.exe`; option "Install the Domain OS app and start it with Windows", on): installed to `Program Files\Domain OS` and started with Windows for every user; it runs only on Domain OS. Toolbox is a list of tools: **Game threads** (while you play, the priorities of the game's own threads by the rules of its profile; CS2 has a factory profile, other games get the rules you add in Game profile and Thread rules), a Cores section that is off by default, the graphics card overclock, the **NVIDIA driver** tool (the driver's 3D settings by sections, with a backup, Restore backup and .nip import and export), cleanup, power plan, system changes, autostart, profiles of the settings and a journal with Put everything back. It never lowers Windows or background programs. One exe of about 8 MB, no runtime to install. See [toolbox/README.md](toolbox/README.md).
- **Runtimes** (option, on): Visual C++ 2015–2022 x64 and x86, the DirectX June 2010 runtime, 7-Zip — downloaded from the vendors; Microsoft files are accepted only with a valid Microsoft signature, and 7-Zip (which has no signature) only as one known version whose SHA-256 matches the value in `Install-Runtimes.ps1`.
- **Driver guide** (Domain OS Setup, Check section, "Drivers guide"; next to it "What's new" shows what changed in this version): a page (opened with your account's normal rights, not as administrator) built for your PC: which drivers to install, in which order, with links to the official pages, and how to install an NVIDIA driver without extras using NVCleanstall. It also checks the monitor's refresh rate and whether the memory runs at its rated speed.
- **Wallpapers** (option, on): the Domain OS pictures are copied to `C:\Windows\Web\Wallpaper\Domain OS`. The desktop gets a slideshow of them (a new picture every 10 minutes, shuffled) and the lock screen gets one of them. A theme "Domain OS" appears in Settings → Personalization → Themes to choose the slideshow again later. Windows has no supported way for a program to turn on a lock screen slideshow, so to get one: Settings → Personalization → Lock screen → Slideshow → Browse → `C:\Windows\Web\Wallpaper\Domain OS`. These are ordinary settings, nothing is locked; Undo puts back the earlier desktop and lock screen pictures. A copy of your earlier picture is kept in `%ProgramData%\Domain OS\Undo\Wallpaper\<account>`, which only that account and administrators can read.
- **Shortcuts:** Start > Domain OS holds two: **Domain OS Setup** and **Domain OS Toolbox**; "Domain OS Toolbox" is on the desktop too.
- **Check Domain OS** (always): Domain OS Setup, Check section. See [Checking](#checking).

### Undo

Domain OS changes settings; it does not cut components out of Windows (the two optional components of the hardware options are removed with Windows' own command and installed again by Undo). That is why it can be taken back.

- **Before any change** Domain OS Setup copies itself to `Program Files\Domain OS\Setup\DomainOS-Setup.exe` (writable by administrators only; if the copy fails, nothing is changed). Undo is part of Setup, so the way back is on the PC even if the install stops part-way: Start > Domain OS > Domain OS Setup, Undo section.
- **Before the first change** the playbook writes down the current state of every registry value, service and scheduled task it may touch (`%ProgramData%\Domain OS\Undo\state.json`, plus a second copy of the original, `state.original.json`, that is written once and never changed). If the state cannot be saved, or a saved state is damaged, the install **stops before any change** and leaves the file as it is.
- **The Undo section** lists what comes back; tick the confirmation and press **Put Windows back**. It puts that state back: registry, service start-up types, scheduled tasks, hibernation, OneDrive, the power plan, taskbar and Start pins, wallpapers and the lock screen, and deletes the record of the chosen options (`HKLM\SOFTWARE\Domain OS\Options`). Then restart. If something could not be put back, the log says what, the saved state is kept, and you run Undo again after the restart. Services and scheduled tasks that Windows does not let administrators change (they belong to TrustedInstaller or SYSTEM) are put back by a one-shot step that runs as SYSTEM and is removed right after.
- **Removed apps** are not restored automatically: the script lists them, reinstalls the Microsoft Store if it was removed, and you install the ones you want from the Store (Quick Assist too).
- **Removed Windows components** (options "No face sign-in", "No fax and scan") are installed again with `Add-WindowsCapability`, which needs Windows Update. If that is not possible, Undo names them and you add them in Settings > System > Optional features; this does not count as a failure.
- **Everything Domain OS added is removed too** (no switch needed): the Domain OS app (Toolbox; its own full reset runs first, then the playbook's values are put back; when that reset cannot put everything back, or a game runs, Undo keeps Toolbox's backups and tells you to close the game and run it again), its autostart task and shortcuts, Domain Net if an older version installed it, the Domain OS Setup task, the right-click menu entries and `DomainOS-Menu.ps1`, the Weekly upkeep and Keep after updates tasks, and the pictures in `C:\Windows\Web\Wallpaper\Domain OS`. After a **complete** Undo (no `FAILED` line) also the Start menu folder, every task under `\Domain OS\`, `HKLM\SOFTWARE\Domain OS`, and the folders `C:\Program Files\Domain OS`, `C:\ProgramData\Domain OS` and `C:\ProgramData\Domain OS Toolbox`. Undo runs from Program Files (Setup's own copy and the files it unpacks there), so the folders are deleted right after it closes by a one-shot SYSTEM task, **Domain OS cleanup after Undo**; anything still in use goes at the next start of Windows, then the task removes itself (it deletes nothing if Domain OS was applied again meanwhile). The log is saved on your desktop first: **Domain OS undo log.txt**.
- **Undo knows every version ever published:** what an earlier version changed and this one does not is put back too. A saved item Undo does not know is not written and Undo then counts as not finished: the saved state is kept and the log names the item.
- **If anything failed**, the saved original state (`C:\ProgramData\Domain OS`), Domain OS Setup (`C:\Program Files\Domain OS`) and the Start menu folder are kept: restart and run Undo again.
- **Lock screen:** Windows Spotlight (the Windows default) comes back, unless Spotlight was off before Domain OS; then the picture you had is set again. Spotlight shows its own pictures after the next sign-in or restart.
- **Without the window:** `DomainOS-Setup.exe --silent --undo` (exit code 0 complete, 1 not complete, 2 nothing saved). The check runs a dry run of Undo (`-WhatIf`) that changes nothing.
- **The saved state is protected:** `%ProgramData%\Domain OS` can be changed only by administrators (inheritance off; SYSTEM and Administrators full control, Users read only). Undo and the installer use a saved file only if SYSTEM, Administrators, TrustedInstaller or an administrator account owns it (a standard account cannot plant one; files that older versions saved under your administrator account are given to the Administrators group), restore only registry values, services and tasks that the playbook's task files can touch, and read saved `.reg` exports value by value instead of importing them.

**Per-user settings and several accounts.** Setup writes the playbook's per-user (HKCU) settings into **every user profile on the PC (signed-in ones and, for the moment of the install, the others from their `NTUSER.DAT`) and into the Default profile for accounts created later**. The saved state and Undo cover **the account that runs Undo** only: other accounts keep the Domain OS per-user settings (pointer acceleration, dark theme, taskbar buttons, suggestions and the rest); change them in Settings there. Taskbar pins, Start pins and wallpapers are changed for the installing account only, and Undo puts them back when that account runs it.

**What Undo does not put back:**
- OneDrive for accounts created later (the default profile's first-sign-in entry stays removed; OneDrive can be installed from microsoft.com or the Store);
- Windows Spotlight on the desktop (if you had it before the Domain OS wallpapers) is switched on again, but this was not tested on every build: if a fixed picture stays after the next sign-in, choose Spotlight in Settings > Personalization > Background;
- Windows Update's to-do entries for Dev Home and the new Outlook (`Orchestrator\UScheduler_Oobe`; Windows writes them again with the next feature update);
- the installed runtimes (Visual C++, DirectX, 7-Zip) — they stay; uninstall them in Settings → Apps if you want;
- the per-user settings of other accounts (see above). The Domain OS pictures in `C:\Windows\Web\Wallpaper\Domain OS` stay only while your desktop still shows one of them (Undo says so).

### Stopping on errors

The install **stops at the first error** in its own steps: every step that runs one of the Domain OS scripts stops the install when the script ends with an error, and the reason is written to `%ProgramData%\Domain OS\Logs\install.log` (a line with `FAILED`). The scripts end without an error when they did their work or had nothing to do. One exception: the runtimes (Visual C++, DirectX, 7-Zip) are downloaded from the vendors, so a server or connection problem only goes to `runtimes.log`; install them again any time with `DomainOS-Setup.exe --silent` (as administrator; it installs again with the options of this PC) or with the next update.

Windows' own actions (registry values, services, scheduled tasks, apps) cannot simply stop on an error, because a service or task that this Windows build does not have would stop every install. Instead, the **last step checks everything**: `Check-DomainOS.ps1 -AfterInstall` compares the PC with the list of every change (`expected.json`, generated from the task files when the playbook is built) for the options you chose. A service, task or app that this build does not have is skipped; any value or state that differs stops the install with an error. Each difference is one line in `%ProgramData%\Domain OS\Logs\check.log`: what, what was expected, what was found, and the task file and line that sets it.

The state for Undo is saved before the first change, so a stopped install can always be undone in the Undo section of Domain OS Setup.

The options you chose are recorded in `HKLM\SOFTWARE\Domain OS\Options` (one value per option). It is Domain OS' own record, not a Windows setting: it is not part of the saved state, and Undo deletes it after a complete undo.

### Checking

**The Check section of Domain OS Setup** checks the PC at any time. It shows the last result; **Check** runs the quick check, **Full** adds the Windows health checks with DISM and sfc. The check only reads: it never changes a setting, a service, a task, an app or a file (the only thing it writes is its report). It shows PASS / WARN / FAIL by area and saves the full report on the desktop (`Domain OS check <date>.txt`). **Archive** puts one zip for the help channel on the desktop (the check report, the Domain OS logs, drivers and processes), with the user name, the PC name and the account SID replaced — send that file when you ask for help. The buttons **Drivers guide** and **What's new** open the driver guide and the notes of this version.

What it checks:
- **every change of the playbook** for the options recorded at the install, as at the end of the install (on another account, the per-user settings of the account that runs the check);
- **Undo is ready**: the data folder's protection (owner, permissions, no links), the saved state (`state.json`, `state.original.json`), the copy of Domain OS Setup in Program Files and Undo's allow-list (it must cover every change), and a **dry run of Undo** (`-WhatIf`) that must finish without a failure;
- the Domain OS scheduled tasks (normal rights, no window), the Toolbox autostart and its version, a missing, disabled or long unused **Weekly upkeep** task (automatic maintenance is off, so nothing else trims the drives), the version applied last or an install that did not finish, `FAILED` lines of the last install and settings an update could not put back, errors of Domain OS programs in the event logs;
- **leftovers of third-party tweaks** (values checked in the Windows 11 26300.10248 binaries): NoLazyMode, SystemResponsiveness below 10, ForceForegroundBoostDecay, processor boost mode other than 1/2 (turns AMD boost off), processor idle disable, SysMain off, memory compression off, EnablePrefetcher/EnableSuperfetch, ClearPageFileAtShutdown, no page file, memory cleaners (ISLC, Mem Reduct, EmptyStandbyList tasks), TcpDelAckTicks 0, MaxNumRssCpus below 2, FastSendDatagramThreshold below 1500, global RSS off, boot timer tweaks (useplatformclock etc.), TRIM off, NVIDIA driver older than 581.94, ThreadDpcEnable 0, EnablePerCpuClockTickScheduling 2, CacheAwareScheduling with bit 0x10, GlobalTimerResolutionRequests, mouse and keyboard queues below 100, changed processor security workarounds (FeatureSettingsOverride), Windows' list of vulnerable drivers switched off, and two network boosters (ExitLag, GearUP and others) running at once. Each finding is a WARN or INFO with the command that puts the Windows value back; the check changes nothing itself;
- **hardware and stability** (reads only): hardware errors Windows recorded in 7 days (WHEA, with the processor number; WARN when the service that records them is off), live kernel dumps (a driver hung without a blue screen, told apart by the stop code in the file), drive errors and resets, debugging modes left on (Driver Verifier, test signing, kernel debugging, safe mode), USB and Bluetooth devices that keep dropping out (14 days), errors and resets of the graphics driver (counted as incidents, NVIDIA events by number and text), the PCIe link of the graphics card, Resizable BAR (NVIDIA), memory speed against the kit's rating, single-channel memory (one module on a desktop, or all modules on one channel), whether hardware GPU scheduling is really in use, Wi-Fi or cable, a monitor on the built-in graphics while a graphics card is in the PC (INFO on laptops), on a laptop its power source, Energy saver and power mode, processor slowdowns by the firmware in 7 days (Kernel-Processor-Power 37) and the NVIDIA card's thermal slowdown counter. Never FAIL; each gives a fix you do by hand. How the PC is built is INFO, not a fault; what cannot be read is reported as "cannot be read";
- **web results in Start**: the policy Domain OS sets and Windows' own switch are shown side by side. Whether the rewritten Windows Search of 26H2 obeys the policy is not proven yet;
- **Windows health**: `DISM /CheckHealth` and `sfc /verifyonly` (read-only; only with **Full**, together they can take several minutes), devices with a driver problem, a pending restart, Windows Update (service, last successful search and install), disk health, unexpected shutdowns and blue screens of the last 7 days (with the stop code, also when Windows error reporting is off; what the PC was doing: running, asleep, in a Fast Startup), how Windows started last and failed Fast Startups, resumes and firmware faults of 30 days, the most frequent errors in the event logs of the last 24 hours, free space on the system drive. Each WARN or FAIL comes with advice in plain words.

A FAIL in the Domain OS part means something is not as Domain OS set it: usually another program or a Windows update changed it, or you changed it yourself in Settings. Installing again with Domain OS Setup (`DomainOS-Setup.exe --silent`, the options of this PC) puts it right; Undo still returns the original state. **Your own choices are not failures:** an ordinary Windows setting (theme, taskbar buttons, notifications, mouse, the UAC slider), the power plan, hibernation or an app you installed again is INFO, "changed since the install".

#### Trying a version, going back, installing a newer one
1. Apply a version. `%ProgramData%\Domain OS\history.log` gets a line `started` before the first change and `applied` after the final check, so an install that was cut off is not taken for a finished one.
2. If you do not like it: Domain OS Setup, **Undo** section, restart. Windows is as it was before; the saved state is used up (if Undo reported a failure, it is kept: run Undo again).
3. Apply the newer version like the first time: it saves a fresh state before its first change.

You can also apply a newer version **over** an older one without undoing: the original state is kept, and whatever the newer version touches in addition is added to it, so one Undo still returns everything.

**What an update puts back:** settings of an earlier version that the new one no longer makes, and everything an option had changed that you ticked last time and not now: services (file indexing, printing, file sharing and the others), the 26H2 pin, drivers from Windows Update, notifications, dark theme, the administrator prompt, hibernation, the power plan, the wallpapers, the taskbar pins, removed Windows components. A value you changed yourself since stays as you set it. Not put back here: removed apps and OneDrive (get them from the Store or microsoft.com), the runtimes and Toolbox (they stay installed). Something Windows refused is named in `install.log` (`NOT PUT BACK`) and tried again by the next install and by Undo.

### Considered and left out

| Change | Why it is not here |
|---|---|
| Timer resolution, `bcdedit` tick options | Since Windows 10 2004 the timer request is per process; no reproducible gain. |
| MMCSS / `SystemResponsiveness` / `NetworkThrottlingIndex` | `SystemResponsiveness` below 10 is invalid (Windows uses 20). `NetworkThrottlingIndex` is real: while any MMCSS thread exists (sound plays) NDIS moves received-packet processing to a worker thread; turning it off is a measurement item, not a proven gain. |
| Disabling Search | Breaks file search; the saved memory is not measurable in frame times. (SysMain always stays on.) |
| Processor idle states off (`IDLEDISABLE`), performance thresholds and check intervals | Idle states off raises temperature and takes boost headroom away; the thresholds are ignored by processors with hardware P-state control (Intel HWP, AMD CPPC). |
| Disabling ~40 ETW sessions and ~120 scheduled tasks | The tasks run in the maintenance window while the PC is idle; they do not run during a game. Only the sessions of the service we disable ourselves are switched off. |
| Disabling `Ndu`, `DPS` | There is a mechanism (`Ndu` sits on the network path) but no measured gain. |
| `SvcHostSplitThresholdInKB` | Saves 100–200 MB of memory, frees no CPU time, and services lose isolation from each other. |
| Dozens of undocumented values under `Control\Power` and `Session Manager\kernel` | We decoded about 580 of them in the 26300.10248 kernel: many are read, none we tried had a measured gain in a game, some do harm (the check warns about those). |
| Disabling fullscreen optimizations | No reproducible gain; the optimizations are what gives flip mode and VRR. |
| Disabling mitigations, VBS, Defender | Measurable on some systems, but it trades away security and anti-cheat support. Not offered. |

If you can show a measured, repeatable improvement for something on this list, open an issue with the numbers.

### How to use
1. Install a clean Windows 11 Pro, 25H2 or 26H2. **Before the first connection to the internet** run `extras/No-WU-Drivers.reg`: otherwise Windows Update installs its own drivers before Domain OS can forbid it. Then finish Windows Update and restart.
2. Download `DomainOS-Setup.exe` and run it. Defender stays on: Setup does not need it switched off.
3. Setup checks the PC (nothing is changed by the check). Choose the options and press **Install**.
4. Restart. Setup opens once by itself, runs the app clean-up for this account and the quick check. Drivers: the **Drivers guide** button in the Check section.
5. After a Windows update (a new build or cumulative update number) Setup opens at the next sign-in and offers **Install again** with the same options, so the update cannot leave Domain OS half applied. **Not now** keeps it quiet for that build.

Later, Start > Domain OS > **Domain OS Setup** changes the options, checks, updates and undoes Domain OS.

### Domain OS Setup
One exe, `DomainOS-Setup.exe`, with the playbook inside. It is the only way to install, check, update and undo Domain OS. The file name carries no number; the installed versions and the channel are at the bottom of the window. Setup is meant to stay: it changes rarely, Domain OS changes come as packages (below). Before any change it copies itself to `Program Files\Domain OS\Setup\DomainOS-Setup.exe` (writable by administrators only); Start > Domain OS holds two shortcuts, **Domain OS Setup** and **Domain OS Toolbox**. On a PC without Domain OS the window goes through the steps PC check, Options, Install and Done; on a PC with Domain OS it has the tabs Options, Check, Update and Undo. The window follows the Windows display language: Russian or English.

- **Options:** the PC check (Windows 11 Pro 25H2 / 26H2, administrator, no restart pending, disk space, internet, power, an earlier Domain OS), then the options, one question per card, a summary and **Install**. The strip above the cards has one bar per change of Windows; the round **i** of an option lists its changes and how to put them back. On a PC with Domain OS the summary shows the current options: press a line to change them and press **Apply**, or **Revert** to go back to what is applied. While the install runs the PC does not go to sleep and Windows asks before a restart. After the install restart Setup opens once by itself, runs the app clean-up for this account and the quick check.
- **Check:** shows the last result. **Check** runs the quick check, **Full** adds DISM and sfc, **Archive** puts one zip for the help channel on the desktop with the user name, PC name and SID replaced. Buttons **Drivers guide** and **What's new**. See [Checking](#checking).
- **Update:** the channel (**Stable** / **Test**, Test only with the tester key) and what it offers: a newer Domain OS package (installed with the options of last time; no new Setup is downloaded) or, rarely, a newer Setup. Nothing is installed without a click.
- **Undo:** the list of what comes back, a confirmation tick and **Put Windows back**. See [Undo](#undo).

**Build check after a Windows update.** At sign-in Setup compares the Windows build (with its update number) with the one Domain OS was installed on. After a Windows update it opens with **Install again** and the same options, so the update cannot leave Domain OS half applied. **Not now** keeps it quiet for that build.

**Nothing is installed as loose scripts.** Setup unpacks Check, Undo, the driver guide and the rest into `Program Files\Domain OS\Setup` for the run and deletes them when the window closes. The one exception is `DomainOS-Menu.ps1` in `Program Files\Domain OS`, used by the right-click menu entries (SHA-256, Unblock, Terminal here as administrator, Show/hide hidden files, the desktop Domain OS submenu), which every install adds for the installing account and Undo removes.

**Where the earlier Start menu tools went:** "Give Windows Update back its defaults" is: untick the two Windows Update options in Setup and Apply (the update puts the values back); "Install runtimes" is `DomainOS-Setup.exe --silent` (installs again with the options of this PC) or the next update; "Check Domain OS" and "Undo Domain OS" are the Check and Undo sections. An update over 2.5.11 or older removes `Program Files\Domain OS\Tools` and `\Guide`, the old shortcuts and the one-time pages.

**Domain OS packages and channels.** The exe carries the Domain OS of its release, so an install works offline. At start Setup reads the signed list of the channel on the site (`update/stable-native.json`; in the test channel also the sealed `update/test-native.bin`). When the list names a newer Domain OS (`"domainos"` entry), the summary shows that version and the size of the download, and **Install** downloads only that package (`domainos-<version>.pkg`, the same format as the payload inside), checks its size and SHA-256 against the signed list (a test package is then opened with the tester key), loads it instead of the payload inside and installs it. Offline or with an unreadable list: the version inside, with a note. A failed download changes nothing and falls back to the version inside. The installed package stays in `Program Files\Domain OS\Setup\domainos.pkg` with its SHA-256 in `HKLM\SOFTWARE\Domain OS\Setup` and is used again (Check, Undo, Apply) only when the hash matches. Each install records its channel there (`Channel`: stable / test). Moving from test to stable, Setup offers the newest stable version even when its number is lower than the installed test one ("same content or older; your options stay"). Setup's own update (the `"setup"` entry, by `setup_version`) downloads the new exe, checks it, puts it into `Program Files\Domain OS\Setup` and restarts it.

**Tester key.** It is the same setting as Toolbox's (`HKCU\Software\DomainScheduler`, `TesterKey` / `TestBuilds`): a key saved in one works in the other. It can be typed in the Update section; **Stable** keeps the key and offers only stable builds.

**Command line** (Setup asks for administrator rights; run it from an administrator terminal to see the output):
- `DomainOS-Setup.exe --silent --options default|all|a,b,c` — the same checks and the same install without the window (no `--options`: the earlier choice of this PC, else the defaults). With the same version and options it installs again, which puts back what another program or a Windows update changed. It installs the version inside Setup; with `--channel stable|test` the newest package of that channel, as the window does. Exit code: 0 installed (restart Windows), 1 the install stopped (`Logs\setup.log`), 2 a check says no, 3 a bad argument or a damaged file, 4 `--channel` could not read the list or load the package (nothing changed).
- `DomainOS-Setup.exe --silent --undo` — Undo without the window. Exit code: 0 complete, 1 not complete, 2 nothing saved.

**How it runs the playbook.** `tools/gen-setup.py` turns `main.yml` and its task files into `playbook/Executables/setup-plan.json` at build time, and `playbook/Executables/Run-Setup.ps1` runs that plan: HKCU values for every user profile and the Default profile, services through the service manager and their Start value, scripts without `runas` as TrustedInstaller, `errorAction` Halt / Log / Ignore, `handleExitCodes`. The progress is in `%ProgramData%\Domain OS\Setup\progress.json`, the log in `%ProgramData%\Domain OS\Logs\setup.log`.

### Build from source
`setup/build.sh` builds `setup/out/DomainOS-Setup.exe`: it writes `playbook/Executables/expected.json` with `tools/gen-expected.py` (the list of every change, with file and line, that the check compares the PC with) and `setup-plan.json` with `tools/gen-setup.py`, packs the playbook folder into the exe (and writes the same payload as `setup/out/domainos-<version>.pkg` for the update lists, `tools/add-domainos.py`) and builds the window with the Toolbox look (its theme, fonts and title bar; llvm-mingw 20260922, as for Toolbox). Setup's own version is in `setup/VERSION`, the Domain OS version in `playbook/playbook.conf`. The Toolbox exe travels inside: the build needs it as `playbook/Executables/DomainScheduler.exe`. Before a build, `python3 tests/run-all.py` runs the test suite (the task files, Undo coverage, every PowerShell script, the guide pages); `setup/lab/setuplab.sh` clicks through the pages under Wine for screenshots. Wine has no PowerShell 5.1, so the install itself is tested on Windows.

**Toolbox** is in this repository too: `toolbox/` holds its full source with the tests. It is a native program: a Rust core (`toolbox/core`, `toolbox/threadmap`) and a C++20 window with Dear ImGui and DirectX 11 (`toolbox/app`), linked into one static exe of about 8 MB. The source follows development, so it can be newer than the released Toolbox. The released Toolbox is installed by Domain OS Setup and updates itself from the signed feed; there is no separate Toolbox download (it runs only on Domain OS).
- `toolbox/build.sh` — builds Toolbox from source on Linux into `toolbox/out/DomainScheduler.exe` (Rust 1.100.0 with the target `x86_64-pc-windows-gnullvm` and llvm-mingw 20260922; see [toolbox/README.md](toolbox/README.md#build-from-source));
- tests: `cargo test --locked --features testsupport` in `toolbox/core` and `cargo test --locked` in `toolbox/threadmap`.

**How Setup is built and tested:** `.github/workflows/setup.yml` builds `DomainOS-Setup.exe` on ubuntu-latest (Toolbox from source inside) and runs it for real on a disposable Windows runner: a silent install, the check, Setup again with fewer options (an update), Undo, and a comparison with the snapshot taken before (`tests/ci/RoundTrip.ps1`), once with the default options and once with all. The exe it builds is a test artifact. The released exe comes from `.github/workflows/setup-release.yml`: it downloads the Toolbox exe of the release, checks its attestation (it must come from `toolbox-build.yml`) and that `playbook.conf` declares that Toolbox version, builds Setup with it inside, attests `DomainOS-Setup.exe` and attaches it with `SHA256SUMS.txt` to the release. Check a download with `gh attestation verify DomainOS-Setup.exe -R 6kane1/DomainOS`, or by SHA-256: `Get-FileHash .\DomainOS-Setup.exe` in PowerShell must match the value in the release notes. Setup's Update section checks every later download against the signed list by itself.

**Proof that a Toolbox exe is built from this source:** Toolbox is built on GitHub's own machines by `.github/workflows/toolbox-build.yml` (tests first), and every exe gets a signed build-provenance attestation. The workflow cross-builds the native exe on ubuntu-latest with the pinned toolchain (`.github/actions/native-toolchain`, llvm-mingw checked by SHA-256), the crates exactly as in `Cargo.lock` (`--locked`) and build paths taken out of the exe (`--remap-path-prefix`), and also attests an SPDX SBOM made by `tools/make-sbom-native.py` (the crates, Dear ImGui, the fonts, the build tools). Check a Toolbox exe built there with the GitHub CLI: `gh attestation verify DomainOS-Toolbox-<version>.exe -R 6kane1/DomainOS` — it names the workflow and the exact commit; a file changed by even one byte fails.

## Team

- **6kane1** — author and developer of Domain OS.
- **Zero Unflesh (zero_wake)** — co-owner of Domain OS and owner of AerialOS. Made a very large contribution to this project.

## License
**Domain OS License** — all rights reserved (see [LICENSE](LICENSE)). You may read the code and use the official releases free of charge on your own PCs. Copying, re-uploading, publishing changed versions or builds based on this code, removing the author notices and selling are not allowed without the author's written permission. Versions published before 18 November 2026 under MIT stay MIT for the copies obtained then.
Windows is a trademark of Microsoft; this project ships no part of Windows.
