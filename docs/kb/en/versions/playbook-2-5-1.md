---
id: "playbook-2-5-1"
title: "Playbook 2.5.1 (14.12.2026)"
section: "versions"
area: "playbook"
order: 100
summary: "Quick Assist is removed always, whatever the options; Undo lists it for the Store."
sources: ["CHANGELOG.md"]
generated: true
---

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
