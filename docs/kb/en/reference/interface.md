---
id: "interface"
title: "Interface"
section: "reference"
area: "interface"
order: 5
summary: "Explorer, taskbar, theme, notifications, UAC prompt, right-click menu, wallpapers."
sources: ["playbook/Configuration/Tasks/"]
generated: true
---

Explorer, taskbar, theme, notifications, UAC prompt, right-click menu, wallpapers.

Cards: 28

| Change | Set to | Option |
|---|---|---|
| [HideFileExt (Advanced)](kb:reference/reg-hidefileext) | `0` (REG_DWORD) | always |
| [LaunchTo (Advanced)](kb:reference/reg-launchto) | `1` (REG_DWORD) | always |
| [SearchboxTaskbarMode (Search)](kb:reference/reg-searchboxtaskbarmode) | `0` (REG_DWORD); `1` (REG_DWORD) | taskbar-clean, !taskbar-clean |
| [ShowTaskViewButton (Advanced)](kb:reference/reg-showtaskviewbutton) | `0` (REG_DWORD) | taskbar-clean |
| [TaskbarMn (Advanced)](kb:reference/reg-taskbarmn) | `0` (REG_DWORD) | taskbar-clean |
| [AppsUseLightTheme (Personalize)](kb:reference/reg-appsuselighttheme) | `0` (REG_DWORD) | ui-dark |
| [SystemUsesLightTheme (Personalize)](kb:reference/reg-systemuseslighttheme) | `0` (REG_DWORD) | ui-dark |
| [IsEnabled (Advanced)](kb:reference/reg-isenabled) | `0` (REG_DWORD) | always |
| [IsResumeAllowed (Configuration)](kb:reference/reg-isresumeallowed) | `0` (REG_DWORD) | always |
| [IsOneDriveResumeAllowed (Configuration)](kb:reference/reg-isonedriveresumeallowed) | `0` (REG_DWORD) | always |
| [EnabledState (1387020943)](kb:reference/reg-enabledstate) | `1` (REG_DWORD) | always |
| [EnabledStateOptions (1387020943)](kb:reference/reg-enabledstateoptions) | `0` (REG_DWORD) | always |
| [Variant (1387020943)](kb:reference/reg-variant) | `0` (REG_DWORD) | always |
| [VariantPayload (1387020943)](kb:reference/reg-variantpayload) | `0` (REG_DWORD) | always |
| [VariantPayloadKind (1387020943)](kb:reference/reg-variantpayloadkind) | `0` (REG_DWORD) | always |
| [Script Set-KeepAfterUpdates.ps1](kb:reference/run-set-keepafterupdates) | runs during the install | always |
| [ToastEnabled (PushNotifications)](kb:reference/reg-toastenabled) | `0` (REG_DWORD) | ui-no-notifications |
| [ConsentPromptBehaviorAdmin (System)](kb:reference/reg-consentpromptbehavioradmin) | `0` (REG_DWORD) | uac-no-prompt |
| [TaskbarEndTask (TaskbarDeveloperSettings)](kb:reference/reg-taskbarendtask) | `1` (REG_DWORD) | always |
| [DisplayParameters (CrashControl)](kb:reference/reg-displayparameters) | `1` (REG_DWORD) | always |
| [Default value of InprocServer32](kb:reference/reg-inprocserver32) | (empty) (REG_SZ) | always |
| [Script Set-ContextMenu.ps1](kb:reference/run-set-contextmenu) | runs during the install | always |
| [RegisteredOwner (CurrentVersion)](kb:reference/reg-registeredowner) | `Domain OS` (REG_SZ) | always |
| [RegisteredOrganization (CurrentVersion)](kb:reference/reg-registeredorganization) | `Domain OS` (REG_SZ) | always |
| [Script Set-DriveLabel.ps1](kb:reference/run-set-drivelabel) | runs during the install | always |
| [JPEGImportQuality (Desktop)](kb:reference/reg-jpegimportquality) | `100` (REG_DWORD) | wallpaper |
| [Script Set-Wallpapers.ps1](kb:reference/run-set-wallpapers) | runs during the install | wallpaper |
| [Script Set-Taskbar.ps1](kb:reference/run-set-taskbar) | runs during the install | taskbar-clean |
