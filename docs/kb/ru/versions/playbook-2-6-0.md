---
id: "playbook-2-6-0"
title: "Изменения Windows (28.12.2026)"
section: "versions"
area: "playbook"
order: 70
summary: "ИИ и Copilot убраны, всегда: приложения Copilot, Microsoft 365 Copilot (Microsoft.MicrosoftOfficeHub) и AI Hub удаляются при любых опциях (раньше только с «Убрать предустановленные приложения»)."
sources: ["CHANGELOG.ru.md"]
generated: true
---

- **ИИ и Copilot убраны, всегда:** приложения Copilot, Microsoft 365 Copilot (`Microsoft.MicrosoftOfficeHub`) и AI Hub удаляются при любых опциях (раньше только с «Убрать предустановленные приложения»). Политики: `AllowRecallEnablement` = 0, `LetAppsAccessSystemAIModels` = 2, Paint (`DisableCocreator`, `DisableGenerativeFill`, `DisableImageCreator`), Блокнот (`DisableAIFeatures`), `TurnOffWindowsCopilot`, `ShowCopilotButton` = 0; Edge: `NewTabPageBingChatEnabled`, `BuiltInAIAPIsEnabled`, `EdgeHistoryAISearchEnabled`, `AIGenThemesEnabled` = 0, `GenAILocalFoundationalModelSettings` = 1.
- **Реклама отключена всегда:** значения ContentDeliveryManager больше не зависят от опции «Убрать предустановленные приложения»; `SoftLandingEnabled` и `SubscribedContent-338388Enabled` (выпали в 2.3.0) вернулись, `SubscribedContent-338387Enabled` новое. Ещё уведомления «Рекомендуемое» и «SmartOptOut», `DisableAccountNotifications`, `AdvertisingInfo\DisabledByGroupPolicy`, `DisableThirdPartySuggestions`, `DisableTailoredExperiencesWithDiagnosticData`, `DisableWidgetsOnLockScreen`; восемь политик Edge (лента новостей, плитки, Rewards, просьбы стать браузером и просмотрщиком PDF по умолчанию, Acrobat, Insider, отзывы).
- **Пуск без раздела «Рекомендуем»:** `HideRecommendedSection`, `HideRecommendedPersonalizedSites`, `Start_TrackProgs` = 0. Вместе с ним из Пуска пропадают недавние файлы и часто используемые программы.
- **Телеметрия:** `DisableOneSettingsDownloads` (выпало в 2.3.0) вернулось, `EnableActivityFeed` = 0.
- **Убрано из плейбука:** `AITEnable`, `PreventHandwritingErrorReports`, `PreventHandwritingDataSharing`, `SilentInstalledAppsEnabled`, `PreInstalledAppsEverEnabled`, `OemPreInstalledAppsEnabled`: ни один проверенный файл Windows 11 26300 их не читает. `svc-no-sensors` больше не трогает службу записи `BcastDVRUserService`. Обновление возвращает всё это как было.
- **Проверка, железо:** монитор на встроенной графике при наличии видеокарты, память в одном канале, ноутбук в режиме энергосбережения, процессор, замедленный прошивкой, ошибки и сбросы дисков (disk 7 / 11 / 51 / 153, 129, Ntfs 55 / 98 / 140), забытые отладочные режимы, служба политики диагностики (без неё Windows не записывает аппаратные ошибки), обрывы USB и Bluetooth за 14 дней.
- **Проверка, видеокарта:** зависания без синего экрана называются по коду живого дампа (0x141 сброшена часть карты, 0x117 вся карта). Читаются события драйвера NVIDIA, в том числе нет дополнительного питания, потеря связи с картой, ошибки видеопамяти и перегрев.
- **Проверка, выключения:** у каждого неожиданного выключения написано, что делал ПК, и считается оно один раз. Новое: как Windows запустилась в последний раз, с предупреждением, если после применения Domain OS полного запуска ещё не было, и неудачные быстрые запуски, пробуждения и сбои прошивки за 30 дней. Все новые проверки только читают.
- **Откат:** закреплённые значки «Пуска» записываются повторно до 5 секунд, если Windows держит их файл открытым. Раньше откат сообщал об одном сбое, и его надо было запустить ещё раз.
- **Обои:** 5 новых картинок, 3840 x 2160, вместо 14 прежних.
