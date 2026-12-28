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

Всего карточек: 92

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
| [DisableOneSettingsDownloads (DataCollection)](kb:reference/reg-disableonesettingsdownloads) | `1` (REG_DWORD) | всегда |
| [CEIPEnable (Windows)](kb:reference/reg-ceipenable) | `0` (REG_DWORD) | всегда |
| [DisableUAR (AppCompat)](kb:reference/reg-disableuar) | `1` (REG_DWORD) | всегда |
| [Disabled (Windows Error Reporting)](kb:reference/reg-disabled) | `1` (REG_DWORD) | всегда |
| [DontReportInfectionInformation (MRT)](kb:reference/reg-dontreportinfectioninformation) | `1` (REG_DWORD) | всегда |
| [AllowInputPersonalization (InputPersonalization)](kb:reference/reg-allowinputpersonalization) | `0` (REG_DWORD) | всегда |
| [AllowLinguisticDataCollection (TextInput)](kb:reference/reg-allowlinguisticdatacollection) | `0` (REG_DWORD) | всегда |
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
| [NewTabPageContentEnabled (Edge)](kb:reference/reg-newtabpagecontentenabled) | `0` (REG_DWORD) | всегда |
| [NewTabPageHideDefaultTopSites (Edge)](kb:reference/reg-newtabpagehidedefaulttopsites) | `1` (REG_DWORD) | всегда |
| [ShowMicrosoftRewards (Edge)](kb:reference/reg-showmicrosoftrewards) | `0` (REG_DWORD) | всегда |
| [DefaultBrowserSettingsCampaignEnabled (Edge)](kb:reference/reg-defaultbrowsersettingscampaignenabled) | `0` (REG_DWORD) | всегда |
| [ShowPDFDefaultRecommendationsEnabled (Edge)](kb:reference/reg-showpdfdefaultrecommendationsenabled) | `0` (REG_DWORD) | всегда |
| [ShowAcrobatSubscriptionButton (Edge)](kb:reference/reg-showacrobatsubscriptionbutton) | `0` (REG_DWORD) | всегда |
| [MicrosoftEdgeInsiderPromotionEnabled (Edge)](kb:reference/reg-microsoftedgeinsiderpromotionenabled) | `0` (REG_DWORD) | всегда |
| [UserFeedbackAllowed (Edge)](kb:reference/reg-userfeedbackallowed) | `0` (REG_DWORD) | всегда |
| [NewTabPageBingChatEnabled (Edge)](kb:reference/reg-newtabpagebingchatenabled) | `0` (REG_DWORD) | всегда |
| [GenAILocalFoundationalModelSettings (Edge)](kb:reference/reg-genailocalfoundationalmodelsettings) | `1` (REG_DWORD) | всегда |
| [BuiltInAIAPIsEnabled (Edge)](kb:reference/reg-builtinaiapisenabled) | `0` (REG_DWORD) | всегда |
| [EdgeHistoryAISearchEnabled (Edge)](kb:reference/reg-edgehistoryaisearchenabled) | `0` (REG_DWORD) | всегда |
| [AIGenThemesEnabled (Edge)](kb:reference/reg-aigenthemesenabled) | `0` (REG_DWORD) | всегда |
| [HttpAcceptLanguageOptOut (User Profile)](kb:reference/reg-httpacceptlanguageoptout) | `1` (REG_DWORD) | всегда |
| [Задача Microsoft Compatibility Appraiser](kb:reference/task-microsoft-compatibility-appraiser) | отключить | всегда |
| [Задача Microsoft Compatibility Appraiser Exp](kb:reference/task-microsoft-compatibility-appraiser-exp) | отключить | всегда |
| [Задача MareBackup](kb:reference/task-marebackup) | отключить | всегда |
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
| [DisabledByGroupPolicy (AdvertisingInfo)](kb:reference/reg-disabledbygrouppolicy) | `1` (REG_DWORD) | всегда |
| [DisableTailoredExperiencesWithDiagnosticData (CloudContent)](kb:reference/reg-disabletailoredexperienceswithdiagnosticdata) | `1` (REG_DWORD) | всегда |
| [DisableThirdPartySuggestions (CloudContent)](kb:reference/reg-disablethirdpartysuggestions) | `1` (REG_DWORD) | всегда |
| [NumberOfSIUFInPeriod (Rules)](kb:reference/reg-numberofsiufinperiod) | `0` (REG_DWORD) | всегда |
| [PublishUserActivities (System)](kb:reference/reg-publishuseractivities) | `0` (REG_DWORD) | всегда |
| [UploadUserActivities (System)](kb:reference/reg-uploaduseractivities) | `0` (REG_DWORD) | всегда |
| [EnableActivityFeed (System)](kb:reference/reg-enableactivityfeed) | `0` (REG_DWORD) | всегда |
| [AllowFindMyDevice (FindMyDevice)](kb:reference/reg-allowfindmydevice) | `0` (REG_DWORD) | всегда |
| [DisableAIDataAnalysis (WindowsAI)](kb:reference/reg-disableaidataanalysis) | `1` (REG_DWORD) | всегда |
| [DisableClickToDo (WindowsAI)](kb:reference/reg-hklm-windowsai-disableclicktodo) | `1` (REG_DWORD) | всегда |
| [DisableClickToDo (WindowsAI)](kb:reference/reg-hkcu-windowsai-disableclicktodo) | `1` (REG_DWORD) | всегда |
| [AllowRecallEnablement (WindowsAI)](kb:reference/reg-allowrecallenablement) | `0` (REG_DWORD) | всегда |
| [LetAppsAccessSystemAIModels (AppPrivacy)](kb:reference/reg-letappsaccesssystemaimodels) | `2` (REG_DWORD) | всегда |
| [DisableCocreator (Paint)](kb:reference/reg-disablecocreator) | `1` (REG_DWORD) | всегда |
| [DisableGenerativeFill (Paint)](kb:reference/reg-disablegenerativefill) | `1` (REG_DWORD) | всегда |
| [DisableImageCreator (Paint)](kb:reference/reg-disableimagecreator) | `1` (REG_DWORD) | всегда |
| [DisableAIFeatures (WindowsNotepad)](kb:reference/reg-disableaifeatures) | `1` (REG_DWORD) | всегда |
| [TurnOffWindowsCopilot (WindowsCopilot)](kb:reference/reg-turnoffwindowscopilot) | `1` (REG_DWORD) | всегда |
| [ShowCopilotButton (Advanced)](kb:reference/reg-showcopilotbutton) | `0` (REG_DWORD) | всегда |
| [Start_IrisRecommendations (Advanced)](kb:reference/reg-start-irisrecommendations) | `0` (REG_DWORD) | всегда |
| [HideRecommendedPersonalizedSites (Explorer)](kb:reference/reg-hiderecommendedpersonalizedsites) | `1` (REG_DWORD) | всегда |
| [HideRecommendedSection (Explorer)](kb:reference/reg-hiderecommendedsection) | `1` (REG_DWORD) | всегда |
| [Start_TrackProgs (Advanced)](kb:reference/reg-start-trackprogs) | `0` (REG_DWORD) | всегда |
| [ScoobeSystemSettingEnabled (UserProfileEngagement)](kb:reference/reg-scoobesystemsettingenabled) | `0` (REG_DWORD) | всегда |
| [DisableSearchBoxSuggestions (Explorer)](kb:reference/reg-disablesearchboxsuggestions) | `1` (REG_DWORD) | всегда |
| [EnableDynamicContentInWSB (Windows Search)](kb:reference/reg-enabledynamiccontentinwsb) | `0` (REG_DWORD) | всегда |
| [AllowOnlineTips (Explorer)](kb:reference/reg-allowonlinetips) | `0` (REG_DWORD) | всегда |
| [SettingsPageVisibility (Explorer)](kb:reference/reg-settingspagevisibility) | `hide:home` (REG_SZ) | всегда |
| [Start_AccountNotifications (Advanced)](kb:reference/reg-start-accountnotifications) | `0` (REG_DWORD) | всегда |
| [ShowSyncProviderNotifications (Advanced)](kb:reference/reg-showsyncprovidernotifications) | `0` (REG_DWORD) | всегда |
| [DisableAccountNotifications (AccountNotifications)](kb:reference/reg-disableaccountnotifications) | `1` (REG_DWORD) | всегда |
| [Enabled (Windows.SystemToast.Suggested)](kb:reference/reg-windows-systemtoast-suggested-enabled) | `0` (REG_DWORD) | всегда |
| [Enabled (Windows.ActionCenter.SmartOptOut)](kb:reference/reg-windows-actioncenter-smartoptout-enabled) | `0` (REG_DWORD) | всегда |
| [AllowNewsAndInterests (Dsh)](kb:reference/reg-allownewsandinterests) | `0` (REG_DWORD) | всегда |
| [DisableWidgetsOnLockScreen (Dsh)](kb:reference/reg-disablewidgetsonlockscreen) | `1` (REG_DWORD) | всегда |
