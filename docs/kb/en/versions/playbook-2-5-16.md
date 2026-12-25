---
id: "playbook-2-5-16"
title: "Changes of Windows (24.12.2026, test)"
section: "versions"
area: "playbook"
order: 60
summary: "AI and Copilot out, always: the apps Copilot, Microsoft 365 Copilot (Microsoft.MicrosoftOfficeHub) and AI Hub are removed whatever the options (before: only with \"Remove preinstalled apps\")."
sources: ["CHANGELOG.md"]
generated: true
---

- **AI and Copilot out, always:** the apps Copilot, Microsoft 365 Copilot (`Microsoft.MicrosoftOfficeHub`) and AI Hub are removed whatever the options (before: only with "Remove preinstalled apps"). Policies: `AllowRecallEnablement` = 0, `LetAppsAccessSystemAIModels` = 2, Paint (`DisableCocreator`, `DisableGenerativeFill`, `DisableImageCreator`), Notepad (`DisableAIFeatures`), `TurnOffWindowsCopilot`, `ShowCopilotButton` = 0; Edge: `NewTabPageBingChatEnabled`, `BuiltInAIAPIsEnabled`, `EdgeHistoryAISearchEnabled`, `AIGenThemesEnabled` = 0, `GenAILocalFoundationalModelSettings` = 1.
- **Advertising off, always:** the values of ContentDeliveryManager no longer depend on the option "Remove preinstalled apps"; `SoftLandingEnabled` and `SubscribedContent-338388Enabled` (dropped in 2.3.0) are back, `SubscribedContent-338387Enabled` is new. Also `HideRecommendedPersonalizedSites`, `HideRecommendedSection`, `Start_TrackProgs` = 0, the toasts "Suggested" and "SmartOptOut", `DisableAccountNotifications`, `AdvertisingInfo\DisabledByGroupPolicy`, `DisableThirdPartySuggestions`, `DisableWidgetsOnLockScreen`; eight Edge policies (news feed, tiles, Rewards, default browser and PDF prompts, Acrobat, Insider, feedback).
- **Telemetry:** `DisableOneSettingsDownloads` (dropped in 2.3.0) is back, `EnableActivityFeed` = 0.
- **Gone from the playbook:** `AITEnable`, `PreventHandwritingErrorReports`, `PreventHandwritingDataSharing`, `SilentInstalledAppsEnabled`, `PreInstalledAppsEverEnabled`, `OemPreInstalledAppsEnabled`: no file of Windows 11 26300 that was checked reads them. An update puts them back.
- **Check:** four read-only hardware checks (test 2.5.15).
