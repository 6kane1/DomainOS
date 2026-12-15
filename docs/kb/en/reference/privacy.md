---
id: "privacy"
title: "Privacy and advertising"
section: "reference"
area: "privacy"
order: 1
summary: "Diagnostic data, advertising, suggestions, Edge extras and data-collection tasks."
sources: ["playbook/Configuration/Tasks/"]
generated: true
---

Diagnostic data, advertising, suggestions, Edge extras and data-collection tasks.

Cards: 62

| Change | Set to | Option |
|---|---|---|
| [AllowTelemetry (DataCollection)](kb:reference/reg-allowtelemetry) | `0` (REG_DWORD) | always |
| [Service DiagTrack](kb:reference/svc-diagtrack) | start type 4 (disabled); stop | always |
| [Service dmwappushservice](kb:reference/svc-dmwappushservice) | start type 4 (disabled); stop | always |
| [Start (Diagtrack-Listener)](kb:reference/reg-diagtrack-listener-start) | `0` (REG_DWORD) | always |
| [DoNotShowFeedbackNotifications (DataCollection)](kb:reference/reg-donotshowfeedbacknotifications) | `1` (REG_DWORD) | always |
| [LimitDiagnosticLogCollection (DataCollection)](kb:reference/reg-limitdiagnosticlogcollection) | `1` (REG_DWORD) | always |
| [LimitDumpCollection (DataCollection)](kb:reference/reg-limitdumpcollection) | `1` (REG_DWORD) | always |
| [DisableTelemetryOptInSettingsUx (DataCollection)](kb:reference/reg-disabletelemetryoptinsettingsux) | `1` (REG_DWORD) | always |
| [CEIPEnable (Windows)](kb:reference/reg-ceipenable) | `0` (REG_DWORD) | always |
| [DisableUAR (AppCompat)](kb:reference/reg-disableuar) | `1` (REG_DWORD) | always |
| [Disabled (Windows Error Reporting)](kb:reference/reg-disabled) | `1` (REG_DWORD) | always |
| [DontReportInfectionInformation (MRT)](kb:reference/reg-dontreportinfectioninformation) | `1` (REG_DWORD) | always |
| [AllowInputPersonalization (InputPersonalization)](kb:reference/reg-allowinputpersonalization) | `0` (REG_DWORD) | always |
| [AllowLinguisticDataCollection (TextInput)](kb:reference/reg-allowlinguisticdatacollection) | `0` (REG_DWORD) | always |
| [PreventHandwritingErrorReports (HandwritingErrorReports)](kb:reference/reg-preventhandwritingerrorreports) | `1` (REG_DWORD) | always |
| [PreventHandwritingDataSharing (TabletPC)](kb:reference/reg-preventhandwritingdatasharing) | `1` (REG_DWORD) | always |
| [Enabled (TIPC)](kb:reference/reg-tipc-enabled) | `0` (REG_DWORD) | always |
| [RestrictImplicitInkCollection (InputPersonalization)](kb:reference/reg-restrictimplicitinkcollection) | `1` (REG_DWORD) | always |
| [RestrictImplicitTextCollection (InputPersonalization)](kb:reference/reg-restrictimplicittextcollection) | `1` (REG_DWORD) | always |
| [HarvestContacts (TrainedDataStore)](kb:reference/reg-harvestcontacts) | `0` (REG_DWORD) | always |
| [HasAccepted (OnlineSpeechPrivacy)](kb:reference/reg-hasaccepted) | `0` (REG_DWORD) | always |
| [DiagnosticData (Edge)](kb:reference/reg-diagnosticdata) | `0` (REG_DWORD) | always |
| [HideFirstRunExperience (Edge)](kb:reference/reg-hidefirstrunexperience) | `1` (REG_DWORD) | always |
| [EdgeShoppingAssistantEnabled (Edge)](kb:reference/reg-edgeshoppingassistantenabled) | `0` (REG_DWORD) | always |
| [ShowRecommendationsEnabled (Edge)](kb:reference/reg-showrecommendationsenabled) | `0` (REG_DWORD) | always |
| [HubsSidebarEnabled (Edge)](kb:reference/reg-hubssidebarenabled) | `0` (REG_DWORD) | always |
| [CreateDesktopShortcutDefault (EdgeUpdate)](kb:reference/reg-createdesktopshortcutdefault) | `0` (REG_DWORD) | always |
| [PersonalizationReportingEnabled (Edge)](kb:reference/reg-personalizationreportingenabled) | `0` (REG_DWORD) | always |
| [Edge3PSerpTelemetryEnabled (Edge)](kb:reference/reg-edge3pserptelemetryenabled) | `0` (REG_DWORD) | always |
| [SpotlightExperiencesAndRecommendationsEnabled (Edge)](kb:reference/reg-spotlightexperiencesandrecommendationsenabled) | `0` (REG_DWORD) | always |
| [HttpAcceptLanguageOptOut (User Profile)](kb:reference/reg-httpacceptlanguageoptout) | `1` (REG_DWORD) | always |
| [Task Microsoft Compatibility Appraiser](kb:reference/task-microsoft-compatibility-appraiser) | disable | always |
| [Task Microsoft Compatibility Appraiser Exp](kb:reference/task-microsoft-compatibility-appraiser-exp) | disable | always |
| [Task MareBackup](kb:reference/task-marebackup) | disable | always |
| [AITEnable (AppCompat)](kb:reference/reg-aitenable) | `0` (REG_DWORD) | always |
| [Task Consolidator](kb:reference/task-consolidator) | disable | always |
| [Task UsbCeip](kb:reference/task-usbceip) | disable | always |
| [Task Microsoft-Windows-DiskDiagnosticDataCollector](kb:reference/task-microsoft-windows-diskdiagnosticdatacollector) | disable | always |
| [Task DmClient](kb:reference/task-dmclient) | disable | always |
| [Task DmClientOnScenarioDownload](kb:reference/task-dmclientonscenariodownload) | disable | always |
| [DisableNotifications (PublicProfile)](kb:reference/reg-publicprofile-disablenotifications) | `1` (REG_DWORD) | always |
| [EnableFirewall (PublicProfile)](kb:reference/reg-publicprofile-enablefirewall) | `1` (REG_DWORD) | always |
| [DisableNotifications (StandardProfile)](kb:reference/reg-standardprofile-disablenotifications) | `1` (REG_DWORD) | always |
| [EnableFirewall (StandardProfile)](kb:reference/reg-standardprofile-enablefirewall) | `1` (REG_DWORD) | always |
| [Enabled (AdvertisingInfo)](kb:reference/reg-advertisinginfo-enabled) | `0` (REG_DWORD) | always |
| [TailoredExperiencesWithDiagnosticDataEnabled (Privacy)](kb:reference/reg-tailoredexperienceswithdiagnosticdataenabled) | `0` (REG_DWORD) | always |
| [NumberOfSIUFInPeriod (Rules)](kb:reference/reg-numberofsiufinperiod) | `0` (REG_DWORD) | always |
| [PublishUserActivities (System)](kb:reference/reg-publishuseractivities) | `0` (REG_DWORD) | always |
| [UploadUserActivities (System)](kb:reference/reg-uploaduseractivities) | `0` (REG_DWORD) | always |
| [AllowFindMyDevice (FindMyDevice)](kb:reference/reg-allowfindmydevice) | `0` (REG_DWORD) | always |
| [DisableAIDataAnalysis (WindowsAI)](kb:reference/reg-disableaidataanalysis) | `1` (REG_DWORD) | always |
| [DisableClickToDo (WindowsAI)](kb:reference/reg-hklm-windowsai-disableclicktodo) | `1` (REG_DWORD) | always |
| [DisableClickToDo (WindowsAI)](kb:reference/reg-hkcu-windowsai-disableclicktodo) | `1` (REG_DWORD) | always |
| [Start_IrisRecommendations (Advanced)](kb:reference/reg-start-irisrecommendations) | `0` (REG_DWORD) | always |
| [ScoobeSystemSettingEnabled (UserProfileEngagement)](kb:reference/reg-scoobesystemsettingenabled) | `0` (REG_DWORD) | always |
| [DisableSearchBoxSuggestions (Explorer)](kb:reference/reg-disablesearchboxsuggestions) | `1` (REG_DWORD) | always |
| [EnableDynamicContentInWSB (Windows Search)](kb:reference/reg-enabledynamiccontentinwsb) | `0` (REG_DWORD) | always |
| [AllowOnlineTips (Explorer)](kb:reference/reg-allowonlinetips) | `0` (REG_DWORD) | always |
| [SettingsPageVisibility (Explorer)](kb:reference/reg-settingspagevisibility) | `hide:home` (REG_SZ) | always |
| [Start_AccountNotifications (Advanced)](kb:reference/reg-start-accountnotifications) | `0` (REG_DWORD) | always |
| [ShowSyncProviderNotifications (Advanced)](kb:reference/reg-showsyncprovidernotifications) | `0` (REG_DWORD) | always |
| [AllowNewsAndInterests (Dsh)](kb:reference/reg-allownewsandinterests) | `0` (REG_DWORD) | always |
