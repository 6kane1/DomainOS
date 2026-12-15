---
id: system-changes
title: System changes
section: toolbox
area: system
order: 19
summary: A short list of Windows settings, each with what it does, what you give up, the exact values and a way back.
sources: [toolbox/app/src/pages/changes_page.cpp, toolbox/core/src/system/tweaks.rs, toolbox/core/src/ffi/pages/other.rs]
---
## What it does

Opens a page with the Windows settings the Domain OS playbook applies. Each entry shows What, Why, You give up and the exact registry values, and has its own **Switch on** / **Switch off**. **Switch on all recommended** switches on every entry that is not on yet. Nothing here touches Defender, Secure Boot, memory integrity or anti-cheats.

| Entry | Values |
|---|---|
| Background recording off (Game DVR) | `HKCU\System\GameConfigStore` `GameDVR_Enabled` = 0; `HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR` `AppCaptureEnabled` = 0, `HistoricalCaptureEnabled` = 0 |
| Pointer acceleration off | `HKCU\Control Panel\Mouse` `MouseSpeed`, `MouseThreshold1`, `MouseThreshold2` = "0" |
| Stay on this Windows release | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` `TargetReleaseVersion` = 1, `ProductVersion` = "Windows 11", `TargetReleaseVersionInfo` = 26H2 on builds 26200 and 26300, otherwise the release this PC runs |
| No drivers from Windows Update | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` `ExcludeWUDriversInQualityUpdate` = 1; `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching` `SearchOrderConfig` = 0 |

What you give up, as the page says: "Record what happened" (Win+Alt+G) no longer works (recording by hand still does); the pointer feels slower on the desktop at first; new Windows feature releases only after switching it off (security updates keep coming); drivers come from the maker's site, not from Windows Update.

## What it writes

- The registry values in the table.
- `%ProgramData%\Domain OS Toolbox\system-changes-backup.json`: the values each entry replaced, saved before it is switched on.

## How to put it back

- **Switch off** on an entry puts the saved values back; without a backup (the change was made by something else, for example the playbook) the Windows defaults are written.
- Factory reset in Parameters switches off every entry Toolbox switched on. [Put everything back](kb:toolbox/put-everything-back) does not touch these settings.

## When you do not need it

When the playbook already applied these settings (the page then shows them as on), or when you want what an entry gives up, for example automatic feature updates or drivers from Windows Update.
