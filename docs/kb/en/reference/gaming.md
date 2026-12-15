---
id: "gaming"
title: "Gaming settings"
section: "reference"
area: "gaming"
order: 4
summary: "Captures, Game Bar, Game Mode, pointer, time slices, GPU scheduling, background interruptions."
sources: ["playbook/Configuration/Tasks/"]
generated: true
---

Captures, Game Bar, Game Mode, pointer, time slices, GPU scheduling, background interruptions.

Cards: 28

| Change | Set to | Option |
|---|---|---|
| [GameDVR_Enabled (GameConfigStore)](kb:reference/reg-gamedvr-enabled) | `0` (REG_DWORD) | always |
| [AppCaptureEnabled (GameDVR)](kb:reference/reg-appcaptureenabled) | `0` (REG_DWORD) | always |
| [AllowGameDVR (GameDVR)](kb:reference/reg-allowgamedvr) | `0` (REG_DWORD) | always |
| [UseNexusForGameBarEnabled (GameBar)](kb:reference/reg-usenexusforgamebarenabled) | `0` (REG_DWORD) | always |
| [ShowStartupPanel (GameBar)](kb:reference/reg-showstartuppanel) | `0` (REG_DWORD) | always |
| [GamePanelStartupTipIndex (GameBar)](kb:reference/reg-gamepanelstartuptipindex) | `3` (REG_DWORD) | always |
| [GamingHomeApp (GamingConfiguration)](kb:reference/reg-gaminghomeapp) | (empty) (REG_SZ) | always |
| [AutoGameModeEnabled (GameBar)](kb:reference/reg-autogamemodeenabled) | `1` (REG_DWORD) | always |
| [AllowAutoGameMode (GameBar)](kb:reference/reg-allowautogamemode) | `1` (REG_DWORD) | always |
| [UserDuckingPreference (Audio)](kb:reference/reg-userduckingpreference) | `3` (REG_DWORD) | always |
| [MouseSpeed (Mouse)](kb:reference/reg-mousespeed) | `0` (REG_SZ) | always |
| [MouseThreshold1 (Mouse)](kb:reference/reg-mousethreshold1) | `0` (REG_SZ) | always |
| [MouseThreshold2 (Mouse)](kb:reference/reg-mousethreshold2) | `0` (REG_SZ) | always |
| [Flags (StickyKeys)](kb:reference/reg-stickykeys-flags) | `506` (REG_SZ) | always |
| [Flags (Keyboard Response)](kb:reference/reg-keyboard-response-flags) | `122` (REG_SZ) | always |
| [Flags (ToggleKeys)](kb:reference/reg-togglekeys-flags) | `58` (REG_SZ) | always |
| [Win32PrioritySeparation (PriorityControl)](kb:reference/reg-win32priorityseparation) | `38` (REG_DWORD) | always |
| [HwSchMode (GraphicsDrivers)](kb:reference/reg-hwschmode) | `2` (REG_DWORD) | always |
| [Script Set-Hypervisor.ps1 -Restore](kb:reference/run-set-hypervisor-restore) | runs during the install | always |
| [MaintenanceDisabled (Maintenance)](kb:reference/reg-maintenancedisabled) | `1` (REG_DWORD) | always |
| [Script Set-Upkeep.ps1](kb:reference/run-set-upkeep) | runs during the install | always |
| [Enabled (FTH)](kb:reference/reg-fth-enabled) | `0` (REG_DWORD) | always |
| [rundll32.exe fthsvc.dll,FthSysprepSpecialize](kb:reference/run-rundll32-fthsvc-dll-fthsysprepspecialize) | runs during the install | always |
| [ActivationType (Windows.Gaming.GameBar.PresenceServer.Internal.PresenceWriter)](kb:reference/reg-activationtype) | `0` (REG_DWORD) | always |
| [Start (NetCore)](kb:reference/reg-netcore-start) | `0` (REG_DWORD) | always |
| [Start (LwtNetLog)](kb:reference/reg-lwtnetlog-start) | `0` (REG_DWORD) | always |
| [Start (WiFiSession)](kb:reference/reg-wifisession-start) | `0` (REG_DWORD) | always |
| [Start (RadioMgr)](kb:reference/reg-radiomgr-start) | `0` (REG_DWORD) | always |
