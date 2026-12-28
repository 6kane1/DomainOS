# Domain OS: history of changes

**English** | [Русский](CHANGELOG.ru.md)

What the [README](README.md) and the [reference](docs/REFERENCE.md) describe is the current behaviour. This file keeps what earlier versions did and when it changed. Newest first; a fact about a range of versions is listed under the newest version of the range or under the version that changed it. Version numbers are the ones the README named; test builds went into the next stable release. The full notes of each release are on the website ("What's new").

## Domain OS Setup

### 2.1.1 (28.12.2026)
- **Install again.** With the same version on the PC and no option changed, the button of the Options tab was grey: an install with failed steps could only be repeated with `--silent`. It now says **Install again** and runs the whole install once more with the same options. The state from before Domain OS stays saved.
- **An install that was cut off** is named as such ("The install did not finish") and is repeated with the same button.
- **The page "Stopped"** has **Install again**: the PC check runs first, then the install. Not shown for a Windows edition that is not supported.
- **Check:** with a mismatch in something Domain OS set, **Install again** leads to the summary of the options. A mismatch of Windows itself, of security or of the hardware does not show it.

### 2.1.0 (28.12.2026)
- **New look, the one of domainos.dev.** A slow moving light in all colours stands behind the window, the open section carries a running strip of the spectrum, titles are larger, texts brighter. The option buttons stand in the bottom bar as on every other page. The functions and options are the same.
- **Background:** the graphics card draws it, at most 60 times a second. It stands still when another window is in front, on battery, when animation effects are off in Windows, and on a PC without a graphics card driver.
- **The window always names the Domain OS version** with its channel in the title bar; during an update it shows both numbers.
- **Restart, not Shut down.** With Windows Fast Startup on, "Shut down" keeps the old kernel, drivers and their settings. The last page of an install and of Undo now says so; without Fast Startup the line is not there.
- **On a laptop** the summary warns before the install when "No sensors, fingerprint, smart cards" is chosen.
- **Option texts:** "Remove the most" names PC Game Pass, which needs the Xbox app; "No sensors, fingerprint, smart cards" names Windows Hello by fingerprint and face.
- **After a restart** the Options tab opens the options, before it showed the PC check. After its own update Setup keeps its language (`--lang`).

### 2.0.2 (24.12.2026)
- **First public version of the new Setup.** It carries everything of the test versions below: the new window, Domain OS packages and the Stable / Test channels. An earlier Setup updates itself to it from its Update section.
- The shade of a summary line under the mouse no longer runs over the lines between the options.

### 2.0.1 (21.12.2026, test)
- **New window.** Before, the options stood in one table of 22 rows with codes, a sidebar and a details column. Now they are seven questions on cards that fly out of a strip where each bar is one change of Windows; the round "i" opens what an option changes (registry value, service, task, app) and how to put it back. A summary comes before the install.
- **The mark of Domain OS is the progress.** Its 273 cells fill in the order the changes are applied; the check marks mismatches red; Undo takes it apart. With "Animation effects" off in Windows everything stands still. The window redraws only when something moves; before, it redrew about 30 times a second always.
- The sections of an installed PC (Options, Check, Update, Undo) are tabs in the title bar. No text is smaller than 13.
- What Setup changes in Windows is the same as before.

### 2.0.0 (17.12.2026, test)
- **Domain OS comes as packages.** The first Setup carried only the Domain OS of its build: a new Domain OS meant a new `DomainOS-Setup.exe`, which the Update section downloaded and started with `--update`. Setup now reads the `"domainos"` entry of the signed lists and downloads only the package (`domainos-<version>.pkg`), checked by size and SHA-256; Setup itself updates rarely, by `"setup_version"`.
- **Channels.** The first Setup offered the newest of the stable and the test list with the tester key (**Test on / Test off**). Setup now has an explicit **Stable / Test** choice, records the channel of each install (`HKLM\SOFTWARE\Domain OS\Setup`, `Channel`) and offers the newest stable version when moving from test back to stable, also with a lower number; the first Setup stopped with "A newer version is installed".
- `--silent --channel stable|test` (exit code 4 when the list or the package does not load). Without it `--silent` installs the payload inside, as before.
- Check, Undo and Apply use the files of the installed version (the kept package); the first Setup used the payload inside the exe.

## Playbook

### 2.6.1 (28.12.2026)
- **SysMain starts during the install.** It was only set back to Automatic, so on a PC where another tweak had switched it off it stood still until the restart. If it cannot start, the install goes on and the reason is in `setup.log`.
- **Check says why SysMain does not run:** a service it depends on is off (`FileInfo`, with the command that puts it back), its start type is changed, or it is set to Automatic and something stops it.

### 2.6.0 (28.12.2026)
- **AI and Copilot out, always:** the apps Copilot, Microsoft 365 Copilot (`Microsoft.MicrosoftOfficeHub`) and AI Hub are removed whatever the options (before: only with "Remove preinstalled apps"). Policies: `AllowRecallEnablement` = 0, `LetAppsAccessSystemAIModels` = 2, Paint (`DisableCocreator`, `DisableGenerativeFill`, `DisableImageCreator`), Notepad (`DisableAIFeatures`), `TurnOffWindowsCopilot`, `ShowCopilotButton` = 0; Edge: `NewTabPageBingChatEnabled`, `BuiltInAIAPIsEnabled`, `EdgeHistoryAISearchEnabled`, `AIGenThemesEnabled` = 0, `GenAILocalFoundationalModelSettings` = 1.
- **Advertising off, always:** the values of ContentDeliveryManager no longer depend on the option "Remove preinstalled apps"; `SoftLandingEnabled` and `SubscribedContent-338388Enabled` (dropped in 2.3.0) are back, `SubscribedContent-338387Enabled` is new. Also the notifications "Suggested" and "SmartOptOut", `DisableAccountNotifications`, `AdvertisingInfo\DisabledByGroupPolicy`, `DisableThirdPartySuggestions`, `DisableTailoredExperiencesWithDiagnosticData`, `DisableWidgetsOnLockScreen`; eight Edge policies (news feed, tiles, Rewards, default browser and PDF prompts, Acrobat, Insider, feedback).
- **Start without "Recommended":** `HideRecommendedSection`, `HideRecommendedPersonalizedSites`, `Start_TrackProgs` = 0. Recent files and the most used programs disappear from Start with it.
- **Telemetry:** `DisableOneSettingsDownloads` (dropped in 2.3.0) is back, `EnableActivityFeed` = 0.
- **Gone from the playbook:** `AITEnable`, `PreventHandwritingErrorReports`, `PreventHandwritingDataSharing`, `SilentInstalledAppsEnabled`, `PreInstalledAppsEverEnabled`, `OemPreInstalledAppsEnabled`: no file of Windows 11 26300 that was checked reads them. `svc-no-sensors` leaves the capture service `BcastDVRUserService` alone. An update puts all of them back.
- **Check, hardware:** a monitor on the built-in graphics while a graphics card is present, memory in one channel, a laptop in a power saving mode, a processor slowed down by firmware, drive errors and resets (disk 7 / 11 / 51 / 153, 129, Ntfs 55 / 98 / 140), debugging modes left on, the Diagnostic Policy Service (with it off Windows records no hardware errors), USB and Bluetooth dropouts of 14 days.
- **Check, graphics card:** hangs without a blue screen are named by the stop code of the live dump (0x141 a part of the card was reset, 0x117 the whole card). The NVIDIA driver's own events are read, among them missing extra power, a card that dropped off the bus, video memory errors and heat.
- **Check, shutdowns:** each unexpected shutdown says what the PC was doing and is counted once. New: how Windows started last, with a warning when it has not started in full since Domain OS was applied, and failed Fast Startups, resumes and firmware faults of 30 days. All new checks only read.
- **Undo:** the Start menu pins are written again for up to 5 seconds when Windows holds their file open. Before, Undo reported one failure and had to be run again.
- **Wallpapers:** 5 new pictures, 3840 x 2160, instead of the 14 earlier ones.

### 2.5.2 (15.12.2026)
- **Domain OS Setup is the only way to install, check, update and undo.** Up to 2.5.1 Domain OS was installed with AME Wizard: you downloaded AME Wizard and `Domain-OS-<version>.apbx`, switched off the four main toggles in Windows Security (since 2.3.0 AME Wizard asked for that before it started; Domain OS did not change Defender, the wizard only needed it quiet while it worked) and switched them back on after the restart, dragged the `.apbx` into AME Wizard, chose the options and started. AME Wizard said that the playbook was not verified (verification is issued by the AME team; this project did not have it). After the restart "What's new in Domain OS" opened. Setup works with Defender on.
- **No loose scripts on the PC.** Up to 2.5.1 the install copied the scripts to `Program Files\Domain OS\Tools` and the driver guide to `Program Files\Domain OS\Guide`, wrote the list of what Undo may restore (`undo-allowlist.txt`) next to them and put six shortcuts into Start > Domain OS: "First steps (drivers)", "What's new in Domain OS", "Install runtimes", "Give Windows Update back its defaults", "Check Domain OS" and "Undo Domain OS". "Undo Domain OS" was installed right after the state was saved, before any change. What's new opened once at the next sign-in through a one-time task, and the clean-up of removed apps ran once more at the next sign-in from a `RunOnce` entry. Now Setup copies itself to `Program Files\Domain OS\Setup` before any change and carries Check, Undo, the driver guide and the rest itself. An update over 2.5.11 or older removes the Tools and Guide folders, the old shortcuts, the one-time tasks and the `RunOnce` entries.
- **"Give Windows Update back its defaults"** (`Restore-Updates.ps1`) is gone: untick the two Windows Update options in Setup and Apply.
- The right-click menu script `DomainOS-Menu.ps1` moved from `Program Files\Domain OS\Tools` to `Program Files\Domain OS`.
- Undo was a script in the Start menu that could be run by hand with `-WhatIf`; the dry run of Undo is now part of the check.
- `DomainOS-Setup.exe --silent --undo`.

### 2.5.1 (14.12.2026)
- **Quick Assist** is removed always, whatever the options; Undo lists it for the Store.
- **Maximum** apps are marked like the basic list, so a feature update does not bring them back.
- **More advertising off, always:** `AllowOnlineTips` = 0, the Settings Home page hidden (`SettingsPageVisibility` = `hide:home`), `EnableDynamicContentInWSB` = 0, `Start_AccountNotifications` = 0, `ShowSyncProviderNotifications` = 0, `AllowFindMyDevice` = 0.
- **Edge extras off, always:** first-run window, shopping assistant, recommendations, sidebar, desktop shortcut after Edge updates; also `PersonalizationReportingEnabled`, `Edge3PSerpTelemetryEnabled`, `SpotlightExperiencesAndRecommendationsEnabled` = 0.
- **Language list:** `HttpAcceptLanguageOptOut` = 1.
- **The telemetry service's trace session** `WMI\Autologger\Diagtrack-Listener` gets `Start` = 0.
- **Delivery Optimization only from Microsoft** (`DODownloadMode` = 0), always.
- **Hardware this PC does not have:** the five options `svc-no-printer`, `svc-no-sharing`, `svc-no-sensors`, `cap-no-face`, `cap-no-fax`, all off by default. The two Windows components are removed with Windows' own command and installed again by Undo.
- **The UAC prompt:** without the tick Domain OS puts right what earlier versions did to it. 2.2.6-2.5.10 set "ask for the password or PIN every time" (`ConsentPromptBehaviorAdmin` = 3), and an earlier tick of the no-prompt option set 0.
- **Domain Net is no longer part of Domain OS** (postponed). 2.4.12-2.5.0 installed it; an install or update removes it (closes it, unloads its WinDivert driver, removes its task, Start menu shortcut and `Program Files\Domain OS\Net` / `ProgramData\Domain OS\Net`; a file still in use goes at the next restart), and the check warns if anything of it is left.
- **Undo removes everything Domain OS added** without a switch. `-RemoveTools` is still accepted for old shortcuts and has no effect any more.
- **Undo knows every version ever published.** Up to 2.5.0 a saved item Undo did not know was skipped and the state deleted; now it is not written, Undo counts as not finished and the state is kept.
- **Lock screen after Undo:** up to 2.5.0 Undo left a fixed picture; now Windows Spotlight comes back unless it was off before Domain OS.
- **Toolbox reset first in Undo:** when the reset cannot put everything back, or a game runs, Undo keeps Toolbox's backups and asks to close the game and run it again.
- **Check:** leftovers of third-party tweaks (values checked in the Windows 11 26300.10248 binaries), then also ThreadDpcEnable, EnablePerCpuClockTickScheduling, CacheAwareScheduling, GlobalTimerResolutionRequests, mouse and keyboard queues, FeatureSettingsOverride, the vulnerable driver list and two network boosters at once; hardware and stability (read only). Your own choices are INFO, "changed since the install", not FAIL.
- **What an update puts back:** settings of an earlier version that the new one no longer makes, and what an option changed that was ticked last time and not now.

### 2.4.17
- **Keep after updates:** a task (`\Domain OS\Keep after updates`, as SYSTEM, at every start) writes the 5 Cross Device Resume values again after Windows updates remove the switch.

### 2.4.16
- **`Win32PrioritySeparation` = 0x26** (the owner's decision of 09.12.2026). 1.6.7-2.4.15 shipped 0x18 (long, fixed slices, no foreground boost, after measurements by Zero Unflesh together with Game Mode). Our A/B test on 19.11.2026 (one PC, CS2 on an empty map, variants alternated) found no measurable difference between 0x18 and 0x26.
- **Right-click menu:** the full menu at once, plus the Domain OS entries.

### 2.3.5
- The driver guide no longer opens by itself after the install; only "What's new" did.

### 2.3.2
- The playbook ships the native Toolbox (one exe of about 8 MB, no runtime to install; settings and data of the earlier Toolbox are kept). A Toolbox 1.16.x did not update itself to it: you installed 2.3.2 over your Domain OS with AME Wizard (the 1.16.x Toolbox showed a card when 2.3.2 was out and could download it).

### 2.3.0
- The Microsoft Store stays even with the "Maximum" option.
- Kept from then on: Tips, Cortana, Maps and Mobile devices (Cross Device).
- Hardware-accelerated GPU scheduling is always on, no longer an option.
- AME Wizard asks to switch off the four main toggles in Windows Security before it starts. Domain OS does not change Defender, the wizard only needs it quiet while it works; switch them back on after the restart.

### 2.2.4
- `Domain-OS-<version>.apbx` is built by `.github/workflows/apbx-build.yml` on GitHub's machines and attested.

### 2.1.9
- **Administrator rights without the UAC prompt** is off by default.

### 2.1.1
- **Notifications off** is off by default.
- The Distributed Link Tracking Client (TrkWks) is put back and set to automatic again: 1.6.7-2.1.0 removed it. On such PCs its saved registration is put back; it starts after the restart.
- Up to 2.1.1 (before the evening of 18.11.2026) the playbook removed the Microsoft Store Spotify together with the advertising stubs and blocked its return. Spotify is no longer removed; the block is lifted on install.
- Up to 2.1.1, `%ProgramData%\Domain OS`, where the state for Undo is saved, had no permissions of its own; a failed state save did not stop the install; Undo was installed last; the driver guide opened with administrator rights. Now the folder gets its own permissions (only administrators can change it) and an existing one is repaired; saved files are used only when an administrator account or Windows wrote them; a failed save stops the install before any change; Undo is installed right after the save; the guide opens with normal rights.

### 2.1.0
- Windows 11 25H2 and 26H2. 24H2 is no longer supported: its security updates have ended.
- The Domain OS app never lowers Windows or background programs.
- 1.4.0-2.1.0 set a Domain OS desktop picture themselves. Installed over them, the original is taken from the state those versions saved before their first change; if it is gone, Undo sets the Windows default picture.

### 2.0
- The rule since then: Defender, SmartScreen, VBS / memory integrity, TPM and Secure Boot are not touched, by the playbook or by Toolbox.

### 1.6.8
- **Game Bar off** (the app stays) and **Xbox mode off**.

### 1.6.2
- 1.5.7-1.6.0 turned the hypervisor start off when virtualization was off in the BIOS (if virtualization was switched on later, memory integrity and VBS would silently not start). The step is gone; installing 1.6.2 or later puts the previous value back.

### 1.6.0
- 1.5.0-1.6.0 switched off more services (diagnostics, sync, small drivers, printing, Bluetooth, the basic services, the restart policy); installing 1.6.0 or later puts all of those back to what they were before the first install.
- The power plan is rebuilt from Balanced, so the processor values of the old "Domain OS Low Latency" plan are gone.

### 1.5.9
- Up to 1.5.8 the playbook switched off diagnostic services, sync and background services and small system drivers; printing and Bluetooth could be switched off with optional ticks. Removed in 1.5.9; installing a newer version puts the previous values back from the saved state.
- `Ndu` and `DPS`: 1.5.0-1.5.8 switched them off; 1.5.9 gave them back.

## Toolbox

### 2.2.0 (28.12.2026)
- **New look, the one of domainos.dev:** the list of tools at the left, the open tool at the right, the sections as tabs in the header. The start page shows the state in one large word with "Turn on" and "Undo everything". No tool or setting was removed.
- **The graphics card draws the window**, before it was the processor (still used when there is no graphics driver). Measured by the author on a 7800X3D and an RTX 5060 at 60 frames a second: 36 ms of one thread per second and 0.6 % of the card. Memory with the window open: about 70 MB, before 20.
- **The moving background** stands still while a game runs, when another window is in front, on battery, when animation effects are off in Windows, and with Parameters > Moving background off. With the window in the tray nothing is drawn.
- **Tray panel** in the same look, its text drawn like in the window. A wide drop-down list no longer leaves the window.

### 1.17.0
- Toolbox is a native program: a Rust core and a C++20 window with Dear ImGui and DirectX 11 in one static exe. The C# / .NET 8 / WPF Toolbox up to 1.16.x stays in the history of `toolbox/`.
- `toolbox-build.yml` cross-builds the native exe on ubuntu-latest with the pinned toolchain and also attests an SPDX SBOM.

### 1.15.0
- Toolbox is built on GitHub's machines by `.github/workflows/toolbox-build.yml`, and every exe gets a signed build-provenance attestation. 1.14.1 and the test builds before 1.15.0 were built before this existed.

### 1.12.0
- Toolbox 1.6-1.11 had optional "test mode" switches that traded protection for speed: memory integrity / VBS / hypervisor off, Spectre and Meltdown workarounds off, exploit-protection defaults off, Defender and SmartScreen policies off. Off by default, switched on only by hand. Removed in 1.12.0; every start and the factory reset put back the values saved before any of them was switched on.
- Toolbox test builds before 1.12.0 could add the running game's exe to Defender's exclusions while it ran. Removed: Toolbox only takes off exclusions such a build left behind (at every start and exit); it never adds any.
