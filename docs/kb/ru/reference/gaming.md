---
id: "gaming"
title: "Игровые настройки"
section: "reference"
area: "gaming"
order: 4
summary: "Запись, Game Bar, игровой режим, указатель, кванты времени, планирование GPU, фоновые прерывания."
sources: ["playbook/Configuration/Tasks/"]
generated: true
---

Запись, Game Bar, игровой режим, указатель, кванты времени, планирование GPU, фоновые прерывания.

Всего карточек: 28

| Изменение | Значение | Опция |
|---|---|---|
| [GameDVR_Enabled (GameConfigStore)](kb:reference/reg-gamedvr-enabled) | `0` (REG_DWORD) | всегда |
| [AppCaptureEnabled (GameDVR)](kb:reference/reg-appcaptureenabled) | `0` (REG_DWORD) | всегда |
| [AllowGameDVR (GameDVR)](kb:reference/reg-allowgamedvr) | `0` (REG_DWORD) | всегда |
| [UseNexusForGameBarEnabled (GameBar)](kb:reference/reg-usenexusforgamebarenabled) | `0` (REG_DWORD) | всегда |
| [ShowStartupPanel (GameBar)](kb:reference/reg-showstartuppanel) | `0` (REG_DWORD) | всегда |
| [GamePanelStartupTipIndex (GameBar)](kb:reference/reg-gamepanelstartuptipindex) | `3` (REG_DWORD) | всегда |
| [GamingHomeApp (GamingConfiguration)](kb:reference/reg-gaminghomeapp) | (empty) (REG_SZ) | всегда |
| [AutoGameModeEnabled (GameBar)](kb:reference/reg-autogamemodeenabled) | `1` (REG_DWORD) | всегда |
| [AllowAutoGameMode (GameBar)](kb:reference/reg-allowautogamemode) | `1` (REG_DWORD) | всегда |
| [UserDuckingPreference (Audio)](kb:reference/reg-userduckingpreference) | `3` (REG_DWORD) | всегда |
| [MouseSpeed (Mouse)](kb:reference/reg-mousespeed) | `0` (REG_SZ) | всегда |
| [MouseThreshold1 (Mouse)](kb:reference/reg-mousethreshold1) | `0` (REG_SZ) | всегда |
| [MouseThreshold2 (Mouse)](kb:reference/reg-mousethreshold2) | `0` (REG_SZ) | всегда |
| [Flags (StickyKeys)](kb:reference/reg-stickykeys-flags) | `506` (REG_SZ) | всегда |
| [Flags (Keyboard Response)](kb:reference/reg-keyboard-response-flags) | `122` (REG_SZ) | всегда |
| [Flags (ToggleKeys)](kb:reference/reg-togglekeys-flags) | `58` (REG_SZ) | всегда |
| [Win32PrioritySeparation (PriorityControl)](kb:reference/reg-win32priorityseparation) | `38` (REG_DWORD) | всегда |
| [HwSchMode (GraphicsDrivers)](kb:reference/reg-hwschmode) | `2` (REG_DWORD) | всегда |
| [Скрипт Set-Hypervisor.ps1 -Restore](kb:reference/run-set-hypervisor-restore) | запускается при установке | всегда |
| [MaintenanceDisabled (Maintenance)](kb:reference/reg-maintenancedisabled) | `1` (REG_DWORD) | всегда |
| [Скрипт Set-Upkeep.ps1](kb:reference/run-set-upkeep) | запускается при установке | всегда |
| [Enabled (FTH)](kb:reference/reg-fth-enabled) | `0` (REG_DWORD) | всегда |
| [rundll32.exe fthsvc.dll,FthSysprepSpecialize](kb:reference/run-rundll32-fthsvc-dll-fthsysprepspecialize) | запускается при установке | всегда |
| [ActivationType (Windows.Gaming.GameBar.PresenceServer.Internal.PresenceWriter)](kb:reference/reg-activationtype) | `0` (REG_DWORD) | всегда |
| [Start (NetCore)](kb:reference/reg-netcore-start) | `0` (REG_DWORD) | всегда |
| [Start (LwtNetLog)](kb:reference/reg-lwtnetlog-start) | `0` (REG_DWORD) | всегда |
| [Start (WiFiSession)](kb:reference/reg-wifisession-start) | `0` (REG_DWORD) | всегда |
| [Start (RadioMgr)](kb:reference/reg-radiomgr-start) | `0` (REG_DWORD) | всегда |
