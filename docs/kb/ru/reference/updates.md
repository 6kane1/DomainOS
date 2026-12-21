---
id: "updates"
title: "Центр обновления Windows"
section: "reference"
area: "updates"
order: 3
summary: "Удержание версии Windows, драйверы из Центра обновления, предварительные сборки, оптимизация доставки."
sources: ["playbook/Configuration/Tasks/"]
generated: true
---

Удержание версии Windows, драйверы из Центра обновления, предварительные сборки, оптимизация доставки.

Всего карточек: 8

| Изменение | Значение | Опция |
|---|---|---|
| [TargetReleaseVersion (WindowsUpdate)](kb:reference/reg-targetreleaseversion) | `1` (REG_DWORD) | updates-no-feature |
| [ProductVersion (WindowsUpdate)](kb:reference/reg-productversion) | `Windows 11` (REG_SZ) | updates-no-feature |
| [TargetReleaseVersionInfo (WindowsUpdate)](kb:reference/reg-targetreleaseversioninfo) | `26H2` (REG_SZ) | updates-no-feature |
| [ExcludeWUDriversInQualityUpdate (WindowsUpdate)](kb:reference/reg-excludewudriversinqualityupdate) | `1` (REG_DWORD) | updates-no-drivers |
| [SearchOrderConfig (DriverSearching)](kb:reference/reg-searchorderconfig) | `0` (REG_DWORD) | updates-no-drivers |
| [AllowBuildPreview (PreviewBuilds)](kb:reference/reg-allowbuildpreview) | `0` (REG_DWORD) | всегда |
| [EnableExperimentation (PreviewBuilds)](kb:reference/reg-enableexperimentation) | `0` (REG_DWORD) | всегда |
| [DODownloadMode (DeliveryOptimization)](kb:reference/reg-dodownloadmode) | `0` (REG_DWORD) | всегда |
