---
id: "interface"
title: "Интерфейс"
section: "reference"
area: "interface"
order: 5
summary: "Проводник, панель задач, тема, уведомления, окно UAC, контекстное меню, обои."
sources: ["playbook/Configuration/Tasks/"]
generated: true
---

Проводник, панель задач, тема, уведомления, окно UAC, контекстное меню, обои.

Всего карточек: 28

| Изменение | Значение | Опция |
|---|---|---|
| [HideFileExt (Advanced)](kb:reference/reg-hidefileext) | `0` (REG_DWORD) | всегда |
| [LaunchTo (Advanced)](kb:reference/reg-launchto) | `1` (REG_DWORD) | всегда |
| [SearchboxTaskbarMode (Search)](kb:reference/reg-searchboxtaskbarmode) | `0` (REG_DWORD); `1` (REG_DWORD) | taskbar-clean, !taskbar-clean |
| [ShowTaskViewButton (Advanced)](kb:reference/reg-showtaskviewbutton) | `0` (REG_DWORD) | taskbar-clean |
| [TaskbarMn (Advanced)](kb:reference/reg-taskbarmn) | `0` (REG_DWORD) | taskbar-clean |
| [AppsUseLightTheme (Personalize)](kb:reference/reg-appsuselighttheme) | `0` (REG_DWORD) | ui-dark |
| [SystemUsesLightTheme (Personalize)](kb:reference/reg-systemuseslighttheme) | `0` (REG_DWORD) | ui-dark |
| [IsEnabled (Advanced)](kb:reference/reg-isenabled) | `0` (REG_DWORD) | всегда |
| [IsResumeAllowed (Configuration)](kb:reference/reg-isresumeallowed) | `0` (REG_DWORD) | всегда |
| [IsOneDriveResumeAllowed (Configuration)](kb:reference/reg-isonedriveresumeallowed) | `0` (REG_DWORD) | всегда |
| [EnabledState (1387020943)](kb:reference/reg-enabledstate) | `1` (REG_DWORD) | всегда |
| [EnabledStateOptions (1387020943)](kb:reference/reg-enabledstateoptions) | `0` (REG_DWORD) | всегда |
| [Variant (1387020943)](kb:reference/reg-variant) | `0` (REG_DWORD) | всегда |
| [VariantPayload (1387020943)](kb:reference/reg-variantpayload) | `0` (REG_DWORD) | всегда |
| [VariantPayloadKind (1387020943)](kb:reference/reg-variantpayloadkind) | `0` (REG_DWORD) | всегда |
| [Скрипт Set-KeepAfterUpdates.ps1](kb:reference/run-set-keepafterupdates) | запускается при установке | всегда |
| [ToastEnabled (PushNotifications)](kb:reference/reg-toastenabled) | `0` (REG_DWORD) | ui-no-notifications |
| [ConsentPromptBehaviorAdmin (System)](kb:reference/reg-consentpromptbehavioradmin) | `0` (REG_DWORD) | uac-no-prompt |
| [TaskbarEndTask (TaskbarDeveloperSettings)](kb:reference/reg-taskbarendtask) | `1` (REG_DWORD) | всегда |
| [DisplayParameters (CrashControl)](kb:reference/reg-displayparameters) | `1` (REG_DWORD) | всегда |
| [Значение по умолчанию ключа InprocServer32](kb:reference/reg-inprocserver32) | (empty) (REG_SZ) | всегда |
| [Скрипт Set-ContextMenu.ps1](kb:reference/run-set-contextmenu) | запускается при установке | всегда |
| [RegisteredOwner (CurrentVersion)](kb:reference/reg-registeredowner) | `Domain OS` (REG_SZ) | всегда |
| [RegisteredOrganization (CurrentVersion)](kb:reference/reg-registeredorganization) | `Domain OS` (REG_SZ) | всегда |
| [Скрипт Set-DriveLabel.ps1](kb:reference/run-set-drivelabel) | запускается при установке | всегда |
| [JPEGImportQuality (Desktop)](kb:reference/reg-jpegimportquality) | `100` (REG_DWORD) | wallpaper |
| [Скрипт Set-Wallpapers.ps1](kb:reference/run-set-wallpapers) | запускается при установке | wallpaper |
| [Скрипт Set-Taskbar.ps1](kb:reference/run-set-taskbar) | запускается при установке | taskbar-clean |
