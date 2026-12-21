---
id: "services"
title: "Services and background work"
section: "reference"
area: "services"
order: 2
summary: "Services and scheduled jobs that are switched off, and the hardware options."
sources: ["playbook/Configuration/Tasks/"]
generated: true
---

Services and scheduled jobs that are switched off, and the hardware options.

Cards: 47

| Change | Set to | Option |
|---|---|---|
| [Task MapsUpdateTask](kb:reference/task-mapsupdatetask) | disable | svc-basic |
| [Task FamilySafetyMonitor](kb:reference/task-familysafetymonitor) | disable | svc-basic |
| [Task FamilySafetyRefreshTask](kb:reference/task-familysafetyrefreshtask) | disable | svc-basic |
| [Task Proxy](kb:reference/task-proxy) | disable | svc-basic |
| [Task Sqm-Tasks](kb:reference/task-sqm-tasks) | disable | svc-basic |
| [StartupBoostEnabled (Edge)](kb:reference/reg-startupboostenabled) | `0` (REG_DWORD) | svc-basic |
| [BackgroundModeEnabled (Edge)](kb:reference/reg-backgroundmodeenabled) | `0` (REG_DWORD) | svc-basic |
| [Service WSearch](kb:reference/svc-wsearch) | start type 4 (disabled); stop | svc-search |
| [LetAppsRunInBackground (AppPrivacy)](kb:reference/reg-letappsruninbackground) | `2` (REG_DWORD) | bg-apps |
| [Service Spooler](kb:reference/svc-spooler) | start type 4 (disabled); stop | svc-no-printer |
| [Service PrintNotify](kb:reference/svc-printnotify) | start type 4 (disabled) | svc-no-printer |
| [Service PrintWorkflowUserSvc](kb:reference/svc-printworkflowusersvc) | start type 4 (disabled) | svc-no-printer |
| [Service LanmanServer](kb:reference/svc-lanmanserver) | start type 4 (disabled); stop | svc-no-sharing |
| [Service WalletService](kb:reference/svc-walletservice) | start type 4 (disabled) | svc-no-sensors |
| [Service SensorService](kb:reference/svc-sensorservice) | start type 4 (disabled) | svc-no-sensors |
| [Service SensrSvc](kb:reference/svc-sensrsvc) | start type 4 (disabled) | svc-no-sensors |
| [Service SensorDataService](kb:reference/svc-sensordataservice) | start type 4 (disabled) | svc-no-sensors |
| [Service SCardSvr](kb:reference/svc-scardsvr) | start type 4 (disabled) | svc-no-sensors |
| [Service ScDeviceEnum](kb:reference/svc-scdeviceenum) | start type 4 (disabled) | svc-no-sensors |
| [Service MapsBroker](kb:reference/svc-mapsbroker) | start type 4 (disabled) | svc-no-sensors |
| [Service WbioSrvc](kb:reference/svc-wbiosrvc) | start type 4 (disabled) | svc-no-sensors |
| [Service lfsvc](kb:reference/svc-lfsvc) | start type 4 (disabled) | svc-no-sensors |
| [Service BcastDVRUserService](kb:reference/svc-bcastdvruserservice) | start type 4 (disabled) | svc-no-sensors |
| [Script Set-Capabilities.ps1 -Group Face](kb:reference/run-set-capabilities-group-face) | runs during the install | cap-no-face |
| [Service Fax](kb:reference/svc-fax) | start type 4 (disabled) | cap-no-fax |
| [Script Set-Capabilities.ps1 -Group FaxScan](kb:reference/run-set-capabilities-group-faxscan) | runs during the install | cap-no-fax |
| [Service WerSvc](kb:reference/svc-wersvc) | start type 4 (disabled) | always |
| [Service PcaSvc](kb:reference/svc-pcasvc) | start type 4 (disabled) | always |
| [DisablePCA (AppCompat)](kb:reference/reg-disablepca) | `1` (REG_DWORD) | always |
| [Service WSAIFabricSvc](kb:reference/svc-wsaifabricsvc) | start type 4 (disabled) | always |
| [Service InventorySvc](kb:reference/svc-inventorysvc) | start type 4 (disabled) | always |
| [Script Set-TrkWks.ps1](kb:reference/run-set-trkwks) | runs during the install | always |
| [Service SysMain](kb:reference/svc-sysmain) | start type 2 (automatic) | always |
| [Task Device](kb:reference/task-device) | disable | always |
| [Task Device User](kb:reference/task-device-user) | disable | always |
| [Task UsageDataFlushing](kb:reference/task-usagedataflushing) | disable | always |
| [Task UsageDataReceiver](kb:reference/task-usagedatareceiver) | disable | always |
| [Task UsageDataReporting](kb:reference/task-usagedatareporting) | disable | always |
| [Task SustainabilityTelemetry](kb:reference/task-sustainabilitytelemetry) | disable | always |
| [Task UsageAndQualityInsights-MaintenanceTask](kb:reference/task-usageandqualityinsights-maintenancetask) | disable | always |
| [Task StartupAppTask](kb:reference/task-startupapptask) | disable | always |
| [Task RecommendedTroubleshootingScanner](kb:reference/task-recommendedtroubleshootingscanner) | disable | always |
| [Task Scheduled](kb:reference/task-scheduled) | disable | always |
| [Task Diagnostics](kb:reference/task-diagnostics) | disable | always |
| [Task AnalyzeSystem](kb:reference/task-analyzesystem) | disable | always |
| [Task WinSAT](kb:reference/task-winsat) | disable | always |
| [Task QueueReporting](kb:reference/task-queuereporting) | disable | always |
