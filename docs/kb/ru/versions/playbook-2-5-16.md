---
id: "playbook-2-5-16"
title: "Изменения Windows (24.12.2026, тест)"
section: "versions"
area: "playbook"
order: 60
summary: "ИИ и Copilot убраны, всегда: приложения Copilot, Microsoft 365 Copilot (Microsoft.MicrosoftOfficeHub) и AI Hub удаляются при любых опциях (раньше только с «Убрать предустановленные приложения»)."
sources: ["CHANGELOG.ru.md"]
generated: true
---

- **ИИ и Copilot убраны, всегда:** приложения Copilot, Microsoft 365 Copilot (`Microsoft.MicrosoftOfficeHub`) и AI Hub удаляются при любых опциях (раньше только с «Убрать предустановленные приложения»). Политики: `AllowRecallEnablement` = 0, `LetAppsAccessSystemAIModels` = 2, Paint (`DisableCocreator`, `DisableGenerativeFill`, `DisableImageCreator`), Блокнот (`DisableAIFeatures`), `TurnOffWindowsCopilot`, `ShowCopilotButton` = 0; Edge: `NewTabPageBingChatEnabled`, `BuiltInAIAPIsEnabled`, `EdgeHistoryAISearchEnabled`, `AIGenThemesEnabled` = 0, `GenAILocalFoundationalModelSettings` = 1.
- **Реклама отключена всегда:** значения ContentDeliveryManager больше не зависят от опции «Убрать предустановленные приложения»; `SoftLandingEnabled` и `SubscribedContent-338388Enabled` (выпали в 2.3.0) вернулись, `SubscribedContent-338387Enabled` новое. Ещё `HideRecommendedPersonalizedSites`, `HideRecommendedSection`, `Start_TrackProgs` = 0, уведомления «Рекомендуемое» и «SmartOptOut», `DisableAccountNotifications`, `AdvertisingInfo\DisabledByGroupPolicy`, `DisableThirdPartySuggestions`, `DisableWidgetsOnLockScreen`; восемь политик Edge (лента новостей, плитки, Rewards, просьбы стать браузером и просмотрщиком PDF по умолчанию, Acrobat, Insider, отзывы).
- **Телеметрия:** `DisableOneSettingsDownloads` (выпало в 2.3.0) вернулось, `EnableActivityFeed` = 0.
- **Убрано из плейбука:** `AITEnable`, `PreventHandwritingErrorReports`, `PreventHandwritingDataSharing`, `SilentInstalledAppsEnabled`, `PreInstalledAppsEverEnabled`, `OemPreInstalledAppsEnabled`: ни один проверенный файл Windows 11 26300 их не читает. Обновление возвращает их как было.
- **Проверка:** четыре проверки железа, только чтение (тест 2.5.15).
