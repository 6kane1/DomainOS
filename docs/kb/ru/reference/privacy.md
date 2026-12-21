---
id: "privacy"
title: "Конфиденциальность и реклама"
section: "reference"
area: "privacy"
order: 1
summary: "Диагностические данные, реклама, подсказки, лишнее в Edge и задачи сбора данных."
sources: ["playbook/Configuration/Tasks/"]
generated: true
---

Диагностические данные, реклама, подсказки, лишнее в Edge и задачи сбора данных.

Всего карточек: 62

| Изменение | Значение | Опция |
|---|---|---|
| [AllowTelemetry (DataCollection)](kb:reference/reg-allowtelemetry) | `0` (REG_DWORD) | всегда |
| [Служба DiagTrack](kb:reference/svc-diagtrack) | тип запуска 4 (отключена); остановить | всегда |
| [Служба dmwappushservice](kb:reference/svc-dmwappushservice) | тип запуска 4 (отключена); остановить | всегда |
| [Start (Diagtrack-Listener)](kb:reference/reg-diagtrack-listener-start) | `0` (REG_DWORD) | всегда |
| [DoNotShowFeedbackNotifications (DataCollection)](kb:reference/reg-donotshowfeedbacknotifications) | `1` (REG_DWORD) | всегда |
| [LimitDiagnosticLogCollection (DataCollection)](kb:reference/reg-limitdiagnosticlogcollection) | `1` (REG_DWORD) | всегда |
| [LimitDumpCollection (DataCollection)](kb:reference/reg-limitdumpcollection) | `1` (REG_DWORD) | всегда |
| [DisableTelemetryOptInSettingsUx (DataCollection)](kb:reference/reg-disabletelemetryoptinsettingsux) | `1` (REG_DWORD) | всегда |
| [CEIPEnable (Windows)](kb:reference/reg-ceipenable) | `0` (REG_DWORD) | всегда |
| [DisableUAR (AppCompat)](kb:reference/reg-disableuar) | `1` (REG_DWORD) | всегда |
| [Disabled (Windows Error Reporting)](kb:reference/reg-disabled) | `1` (REG_DWORD) | всегда |
| [DontReportInfectionInformation (MRT)](kb:reference/reg-dontreportinfectioninformation) | `1` (REG_DWORD) | всегда |
| [AllowInputPersonalization (InputPersonalization)](kb:reference/reg-allowinputpersonalization) | `0` (REG_DWORD) | всегда |
| [AllowLinguisticDataCollection (TextInput)](kb:reference/reg-allowlinguisticdatacollection) | `0` (REG_DWORD) | всегда |
| [PreventHandwritingErrorReports (HandwritingErrorReports)](kb:reference/reg-preventhandwritingerrorreports) | `1` (REG_DWORD) | всегда |
| [PreventHandwritingDataSharing (TabletPC)](kb:reference/reg-preventhandwritingdatasharing) | `1` (REG_DWORD) | всегда |
| [Enabled (TIPC)](kb:reference/reg-tipc-enabled) | `0` (REG_DWORD) | всегда |
| [RestrictImplicitInkCollection (InputPersonalization)](kb:reference/reg-restrictimplicitinkcollection) | `1` (REG_DWORD) | всегда |
| [RestrictImplicitTextCollection (InputPersonalization)](kb:reference/reg-restrictimplicittextcollection) | `1` (REG_DWORD) | всегда |
| [HarvestContacts (TrainedDataStore)](kb:reference/reg-harvestcontacts) | `0` (REG_DWORD) | всегда |
| [HasAccepted (OnlineSpeechPrivacy)](kb:reference/reg-hasaccepted) | `0` (REG_DWORD) | всегда |
| [DiagnosticData (Edge)](kb:reference/reg-diagnosticdata) | `0` (REG_DWORD) | всегда |
| [HideFirstRunExperience (Edge)](kb:reference/reg-hidefirstrunexperience) | `1` (REG_DWORD) | всегда |
| [EdgeShoppingAssistantEnabled (Edge)](kb:reference/reg-edgeshoppingassistantenabled) | `0` (REG_DWORD) | всегда |
| [ShowRecommendationsEnabled (Edge)](kb:reference/reg-showrecommendationsenabled) | `0` (REG_DWORD) | всегда |
| [HubsSidebarEnabled (Edge)](kb:reference/reg-hubssidebarenabled) | `0` (REG_DWORD) | всегда |
| [CreateDesktopShortcutDefault (EdgeUpdate)](kb:reference/reg-createdesktopshortcutdefault) | `0` (REG_DWORD) | всегда |
| [PersonalizationReportingEnabled (Edge)](kb:reference/reg-personalizationreportingenabled) | `0` (REG_DWORD) | всегда |
| [Edge3PSerpTelemetryEnabled (Edge)](kb:reference/reg-edge3pserptelemetryenabled) | `0` (REG_DWORD) | всегда |
| [SpotlightExperiencesAndRecommendationsEnabled (Edge)](kb:reference/reg-spotlightexperiencesandrecommendationsenabled) | `0` (REG_DWORD) | всегда |
| [HttpAcceptLanguageOptOut (User Profile)](kb:reference/reg-httpacceptlanguageoptout) | `1` (REG_DWORD) | всегда |
| [Задача Microsoft Compatibility Appraiser](kb:reference/task-microsoft-compatibility-appraiser) | отключить | всегда |
| [Задача Microsoft Compatibility Appraiser Exp](kb:reference/task-microsoft-compatibility-appraiser-exp) | отключить | всегда |
| [Задача MareBackup](kb:reference/task-marebackup) | отключить | всегда |
| [AITEnable (AppCompat)](kb:reference/reg-aitenable) | `0` (REG_DWORD) | всегда |
| [Задача Consolidator](kb:reference/task-consolidator) | отключить | всегда |
| [Задача UsbCeip](kb:reference/task-usbceip) | отключить | всегда |
| [Задача Microsoft-Windows-DiskDiagnosticDataCollector](kb:reference/task-microsoft-windows-diskdiagnosticdatacollector) | отключить | всегда |
| [Задача DmClient](kb:reference/task-dmclient) | отключить | всегда |
| [Задача DmClientOnScenarioDownload](kb:reference/task-dmclientonscenariodownload) | отключить | всегда |
| [DisableNotifications (PublicProfile)](kb:reference/reg-publicprofile-disablenotifications) | `1` (REG_DWORD) | всегда |
| [EnableFirewall (PublicProfile)](kb:reference/reg-publicprofile-enablefirewall) | `1` (REG_DWORD) | всегда |
| [DisableNotifications (StandardProfile)](kb:reference/reg-standardprofile-disablenotifications) | `1` (REG_DWORD) | всегда |
| [EnableFirewall (StandardProfile)](kb:reference/reg-standardprofile-enablefirewall) | `1` (REG_DWORD) | всегда |
| [Enabled (AdvertisingInfo)](kb:reference/reg-advertisinginfo-enabled) | `0` (REG_DWORD) | всегда |
| [TailoredExperiencesWithDiagnosticDataEnabled (Privacy)](kb:reference/reg-tailoredexperienceswithdiagnosticdataenabled) | `0` (REG_DWORD) | всегда |
| [NumberOfSIUFInPeriod (Rules)](kb:reference/reg-numberofsiufinperiod) | `0` (REG_DWORD) | всегда |
| [PublishUserActivities (System)](kb:reference/reg-publishuseractivities) | `0` (REG_DWORD) | всегда |
| [UploadUserActivities (System)](kb:reference/reg-uploaduseractivities) | `0` (REG_DWORD) | всегда |
| [AllowFindMyDevice (FindMyDevice)](kb:reference/reg-allowfindmydevice) | `0` (REG_DWORD) | всегда |
| [DisableAIDataAnalysis (WindowsAI)](kb:reference/reg-disableaidataanalysis) | `1` (REG_DWORD) | всегда |
| [DisableClickToDo (WindowsAI)](kb:reference/reg-hklm-windowsai-disableclicktodo) | `1` (REG_DWORD) | всегда |
| [DisableClickToDo (WindowsAI)](kb:reference/reg-hkcu-windowsai-disableclicktodo) | `1` (REG_DWORD) | всегда |
| [Start_IrisRecommendations (Advanced)](kb:reference/reg-start-irisrecommendations) | `0` (REG_DWORD) | всегда |
| [ScoobeSystemSettingEnabled (UserProfileEngagement)](kb:reference/reg-scoobesystemsettingenabled) | `0` (REG_DWORD) | всегда |
| [DisableSearchBoxSuggestions (Explorer)](kb:reference/reg-disablesearchboxsuggestions) | `1` (REG_DWORD) | всегда |
| [EnableDynamicContentInWSB (Windows Search)](kb:reference/reg-enabledynamiccontentinwsb) | `0` (REG_DWORD) | всегда |
| [AllowOnlineTips (Explorer)](kb:reference/reg-allowonlinetips) | `0` (REG_DWORD) | всегда |
| [SettingsPageVisibility (Explorer)](kb:reference/reg-settingspagevisibility) | `hide:home` (REG_SZ) | всегда |
| [Start_AccountNotifications (Advanced)](kb:reference/reg-start-accountnotifications) | `0` (REG_DWORD) | всегда |
| [ShowSyncProviderNotifications (Advanced)](kb:reference/reg-showsyncprovidernotifications) | `0` (REG_DWORD) | всегда |
| [AllowNewsAndInterests (Dsh)](kb:reference/reg-allownewsandinterests) | `0` (REG_DWORD) | всегда |
