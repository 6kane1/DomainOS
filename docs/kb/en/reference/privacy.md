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

Cards: 92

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
| [DisableOneSettingsDownloads (DataCollection)](kb:reference/reg-disableonesettingsdownloads) | `1` (REG_DWORD) | always |
| [CEIPEnable (Windows)](kb:reference/reg-ceipenable) | `0` (REG_DWORD) | always |
| [DisableUAR (AppCompat)](kb:reference/reg-disableuar) | `1` (REG_DWORD) | always |
| [Disabled (Windows Error Reporting)](kb:reference/reg-disabled) | `1` (REG_DWORD) | always |
| [DontReportInfectionInformation (MRT)](kb:reference/reg-dontreportinfectioninformation) | `1` (REG_DWORD) | always |
| [AllowInputPersonalization (InputPersonalization)](kb:reference/reg-allowinputpersonalization) | `0` (REG_DWORD) | always |
| [AllowLinguisticDataCollection (TextInput)](kb:reference/reg-allowlinguisticdatacollection) | `0` (REG_DWORD) | always |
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
| [NewTabPageContentEnabled (Edge)](kb:reference/reg-newtabpagecontentenabled) | `0` (REG_DWORD) | always |
| [NewTabPageHideDefaultTopSites (Edge)](kb:reference/reg-newtabpagehidedefaulttopsites) | `1` (REG_DWORD) | always |
| [ShowMicrosoftRewards (Edge)](kb:reference/reg-showmicrosoftrewards) | `0` (REG_DWORD) | always |
| [DefaultBrowserSettingsCampaignEnabled (Edge)](kb:reference/reg-defaultbrowsersettingscampaignenabled) | `0` (REG_DWORD) | always |
| [ShowPDFDefaultRecommendationsEnabled (Edge)](kb:reference/reg-showpdfdefaultrecommendationsenabled) | `0` (REG_DWORD) | always |
| [ShowAcrobatSubscriptionButton (Edge)](kb:reference/reg-showacrobatsubscriptionbutton) | `0` (REG_DWORD) | always |
| [MicrosoftEdgeInsiderPromotionEnabled (Edge)](kb:reference/reg-microsoftedgeinsiderpromotionenabled) | `0` (REG_DWORD) | always |
| [UserFeedbackAllowed (Edge)](kb:reference/reg-userfeedbackallowed) | `0` (REG_DWORD) | always |
| [NewTabPageBingChatEnabled (Edge)](kb:reference/reg-newtabpagebingchatenabled) | `0` (REG_DWORD) | always |
| [GenAILocalFoundationalModelSettings (Edge)](kb:reference/reg-genailocalfoundationalmodelsettings) | `1` (REG_DWORD) | always |
| [BuiltInAIAPIsEnabled (Edge)](kb:reference/reg-builtinaiapisenabled) | `0` (REG_DWORD) | always |
| [EdgeHistoryAISearchEnabled (Edge)](kb:reference/reg-edgehistoryaisearchenabled) | `0` (REG_DWORD) | always |
| [AIGenThemesEnabled (Edge)](kb:reference/reg-aigenthemesenabled) | `0` (REG_DWORD) | always |
| [HttpAcceptLanguageOptOut (User Profile)](kb:reference/reg-httpacceptlanguageoptout) | `1` (REG_DWORD) | always |
| [Task Microsoft Compatibility Appraiser](kb:reference/task-microsoft-compatibility-appraiser) | disable | always |
| [Task Microsoft Compatibility Appraiser Exp](kb:reference/task-microsoft-compatibility-appraiser-exp) | disable | always |
| [Task MareBackup](kb:reference/task-marebackup) | disable | always |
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
| [DisabledByGroupPolicy (AdvertisingInfo)](kb:reference/reg-disabledbygrouppolicy) | `1` (REG_DWORD) | always |
| [DisableTailoredExperiencesWithDiagnosticData (CloudContent)](kb:reference/reg-disabletailoredexperienceswithdiagnosticdata) | `1` (REG_DWORD) | always |
| [DisableThirdPartySuggestions (CloudContent)](kb:reference/reg-disablethirdpartysuggestions) | `1` (REG_DWORD) | always |
| [NumberOfSIUFInPeriod (Rules)](kb:reference/reg-numberofsiufinperiod) | `0` (REG_DWORD) | always |
| [PublishUserActivities (System)](kb:reference/reg-publishuseractivities) | `0` (REG_DWORD) | always |
| [UploadUserActivities (System)](kb:reference/reg-uploaduseractivities) | `0` (REG_DWORD) | always |
| [EnableActivityFeed (System)](kb:reference/reg-enableactivityfeed) | `0` (REG_DWORD) | always |
| [AllowFindMyDevice (FindMyDevice)](kb:reference/reg-allowfindmydevice) | `0` (REG_DWORD) | always |
| [DisableAIDataAnalysis (WindowsAI)](kb:reference/reg-disableaidataanalysis) | `1` (REG_DWORD) | always |
| [DisableClickToDo (WindowsAI)](kb:reference/reg-hklm-windowsai-disableclicktodo) | `1` (REG_DWORD) | always |
| [DisableClickToDo (WindowsAI)](kb:reference/reg-hkcu-windowsai-disableclicktodo) | `1` (REG_DWORD) | always |
| [AllowRecallEnablement (WindowsAI)](kb:reference/reg-allowrecallenablement) | `0` (REG_DWORD) | always |
| [LetAppsAccessSystemAIModels (AppPrivacy)](kb:reference/reg-letappsaccesssystemaimodels) | `2` (REG_DWORD) | always |
| [DisableCocreator (Paint)](kb:reference/reg-disablecocreator) | `1` (REG_DWORD) | always |
| [DisableGenerativeFill (Paint)](kb:reference/reg-disablegenerativefill) | `1` (REG_DWORD) | always |
| [DisableImageCreator (Paint)](kb:reference/reg-disableimagecreator) | `1` (REG_DWORD) | always |
| [DisableAIFeatures (WindowsNotepad)](kb:reference/reg-disableaifeatures) | `1` (REG_DWORD) | always |
| [TurnOffWindowsCopilot (WindowsCopilot)](kb:reference/reg-turnoffwindowscopilot) | `1` (REG_DWORD) | always |
| [ShowCopilotButton (Advanced)](kb:reference/reg-showcopilotbutton) | `0` (REG_DWORD) | always |
| [Start_IrisRecommendations (Advanced)](kb:reference/reg-start-irisrecommendations) | `0` (REG_DWORD) | always |
| [HideRecommendedPersonalizedSites (Explorer)](kb:reference/reg-hiderecommendedpersonalizedsites) | `1` (REG_DWORD) | always |
| [HideRecommendedSection (Explorer)](kb:reference/reg-hiderecommendedsection) | `1` (REG_DWORD) | always |
| [Start_TrackProgs (Advanced)](kb:reference/reg-start-trackprogs) | `0` (REG_DWORD) | always |
| [ScoobeSystemSettingEnabled (UserProfileEngagement)](kb:reference/reg-scoobesystemsettingenabled) | `0` (REG_DWORD) | always |
| [DisableSearchBoxSuggestions (Explorer)](kb:reference/reg-disablesearchboxsuggestions) | `1` (REG_DWORD) | always |
| [EnableDynamicContentInWSB (Windows Search)](kb:reference/reg-enabledynamiccontentinwsb) | `0` (REG_DWORD) | always |
| [AllowOnlineTips (Explorer)](kb:reference/reg-allowonlinetips) | `0` (REG_DWORD) | always |
| [SettingsPageVisibility (Explorer)](kb:reference/reg-settingspagevisibility) | `hide:home` (REG_SZ) | always |
| [Start_AccountNotifications (Advanced)](kb:reference/reg-start-accountnotifications) | `0` (REG_DWORD) | always |
| [ShowSyncProviderNotifications (Advanced)](kb:reference/reg-showsyncprovidernotifications) | `0` (REG_DWORD) | always |
| [DisableAccountNotifications (AccountNotifications)](kb:reference/reg-disableaccountnotifications) | `1` (REG_DWORD) | always |
| [Enabled (Windows.SystemToast.Suggested)](kb:reference/reg-windows-systemtoast-suggested-enabled) | `0` (REG_DWORD) | always |
| [Enabled (Windows.ActionCenter.SmartOptOut)](kb:reference/reg-windows-actioncenter-smartoptout-enabled) | `0` (REG_DWORD) | always |
| [AllowNewsAndInterests (Dsh)](kb:reference/reg-allownewsandinterests) | `0` (REG_DWORD) | always |
| [DisableWidgetsOnLockScreen (Dsh)](kb:reference/reg-disablewidgetsonlockscreen) | `1` (REG_DWORD) | always |
