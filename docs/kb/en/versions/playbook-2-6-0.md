---
id: "playbook-2-6-0"
title: "Changes of Windows (28.12.2026)"
section: "versions"
area: "playbook"
order: 70
summary: "AI and Copilot out, always: the apps Copilot, Microsoft 365 Copilot (Microsoft.MicrosoftOfficeHub) and AI Hub are removed whatever the options (before: only with \"Remove preinstalled apps\")."
sources: ["CHANGELOG.md"]
generated: true
---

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
