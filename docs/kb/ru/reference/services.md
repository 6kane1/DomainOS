---
id: "services"
title: "Службы и фоновая работа"
section: "reference"
area: "services"
order: 2
summary: "Службы и задачи планировщика, которые выключаются, и опции для отсутствующего оборудования."
sources: ["playbook/Configuration/Tasks/"]
generated: true
---

Службы и задачи планировщика, которые выключаются, и опции для отсутствующего оборудования.

Всего карточек: 47

| Изменение | Значение | Опция |
|---|---|---|
| [Задача MapsUpdateTask](kb:reference/task-mapsupdatetask) | отключить | svc-basic |
| [Задача FamilySafetyMonitor](kb:reference/task-familysafetymonitor) | отключить | svc-basic |
| [Задача FamilySafetyRefreshTask](kb:reference/task-familysafetyrefreshtask) | отключить | svc-basic |
| [Задача Proxy](kb:reference/task-proxy) | отключить | svc-basic |
| [Задача Sqm-Tasks](kb:reference/task-sqm-tasks) | отключить | svc-basic |
| [StartupBoostEnabled (Edge)](kb:reference/reg-startupboostenabled) | `0` (REG_DWORD) | svc-basic |
| [BackgroundModeEnabled (Edge)](kb:reference/reg-backgroundmodeenabled) | `0` (REG_DWORD) | svc-basic |
| [Служба WSearch](kb:reference/svc-wsearch) | тип запуска 4 (отключена); остановить | svc-search |
| [LetAppsRunInBackground (AppPrivacy)](kb:reference/reg-letappsruninbackground) | `2` (REG_DWORD) | bg-apps |
| [Служба Spooler](kb:reference/svc-spooler) | тип запуска 4 (отключена); остановить | svc-no-printer |
| [Служба PrintNotify](kb:reference/svc-printnotify) | тип запуска 4 (отключена) | svc-no-printer |
| [Служба PrintWorkflowUserSvc](kb:reference/svc-printworkflowusersvc) | тип запуска 4 (отключена) | svc-no-printer |
| [Служба LanmanServer](kb:reference/svc-lanmanserver) | тип запуска 4 (отключена); остановить | svc-no-sharing |
| [Служба WalletService](kb:reference/svc-walletservice) | тип запуска 4 (отключена) | svc-no-sensors |
| [Служба SensorService](kb:reference/svc-sensorservice) | тип запуска 4 (отключена) | svc-no-sensors |
| [Служба SensrSvc](kb:reference/svc-sensrsvc) | тип запуска 4 (отключена) | svc-no-sensors |
| [Служба SensorDataService](kb:reference/svc-sensordataservice) | тип запуска 4 (отключена) | svc-no-sensors |
| [Служба SCardSvr](kb:reference/svc-scardsvr) | тип запуска 4 (отключена) | svc-no-sensors |
| [Служба ScDeviceEnum](kb:reference/svc-scdeviceenum) | тип запуска 4 (отключена) | svc-no-sensors |
| [Служба MapsBroker](kb:reference/svc-mapsbroker) | тип запуска 4 (отключена) | svc-no-sensors |
| [Служба WbioSrvc](kb:reference/svc-wbiosrvc) | тип запуска 4 (отключена) | svc-no-sensors |
| [Служба lfsvc](kb:reference/svc-lfsvc) | тип запуска 4 (отключена) | svc-no-sensors |
| [Служба BcastDVRUserService](kb:reference/svc-bcastdvruserservice) | тип запуска 4 (отключена) | svc-no-sensors |
| [Скрипт Set-Capabilities.ps1 -Group Face](kb:reference/run-set-capabilities-group-face) | запускается при установке | cap-no-face |
| [Служба Fax](kb:reference/svc-fax) | тип запуска 4 (отключена) | cap-no-fax |
| [Скрипт Set-Capabilities.ps1 -Group FaxScan](kb:reference/run-set-capabilities-group-faxscan) | запускается при установке | cap-no-fax |
| [Служба WerSvc](kb:reference/svc-wersvc) | тип запуска 4 (отключена) | всегда |
| [Служба PcaSvc](kb:reference/svc-pcasvc) | тип запуска 4 (отключена) | всегда |
| [DisablePCA (AppCompat)](kb:reference/reg-disablepca) | `1` (REG_DWORD) | всегда |
| [Служба WSAIFabricSvc](kb:reference/svc-wsaifabricsvc) | тип запуска 4 (отключена) | всегда |
| [Служба InventorySvc](kb:reference/svc-inventorysvc) | тип запуска 4 (отключена) | всегда |
| [Скрипт Set-TrkWks.ps1](kb:reference/run-set-trkwks) | запускается при установке | всегда |
| [Служба SysMain](kb:reference/svc-sysmain) | тип запуска 2 (автоматически) | всегда |
| [Задача Device](kb:reference/task-device) | отключить | всегда |
| [Задача Device User](kb:reference/task-device-user) | отключить | всегда |
| [Задача UsageDataFlushing](kb:reference/task-usagedataflushing) | отключить | всегда |
| [Задача UsageDataReceiver](kb:reference/task-usagedatareceiver) | отключить | всегда |
| [Задача UsageDataReporting](kb:reference/task-usagedatareporting) | отключить | всегда |
| [Задача SustainabilityTelemetry](kb:reference/task-sustainabilitytelemetry) | отключить | всегда |
| [Задача UsageAndQualityInsights-MaintenanceTask](kb:reference/task-usageandqualityinsights-maintenancetask) | отключить | всегда |
| [Задача StartupAppTask](kb:reference/task-startupapptask) | отключить | всегда |
| [Задача RecommendedTroubleshootingScanner](kb:reference/task-recommendedtroubleshootingscanner) | отключить | всегда |
| [Задача Scheduled](kb:reference/task-scheduled) | отключить | всегда |
| [Задача Diagnostics](kb:reference/task-diagnostics) | отключить | всегда |
| [Задача AnalyzeSystem](kb:reference/task-analyzesystem) | отключить | всегда |
| [Задача WinSAT](kb:reference/task-winsat) | отключить | всегда |
| [Задача QueueReporting](kb:reference/task-queuereporting) | отключить | всегда |
