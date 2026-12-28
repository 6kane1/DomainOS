---
id: index
title: Toolbox tools
section: toolbox
area: overview
order: 0
summary: Domain OS Toolbox is the Domain OS app, a list of separate tools that each act only when and how their card says.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/README.md, toolbox/core/src/native/settings_backend.rs, toolbox/core/src/system/maintenance.rs]
---
## What it is

Domain OS Toolbox (`DomainScheduler.exe`) is the user-mode app of Domain OS. Domain OS Setup installs it with the option **Toolbox** (on by default): the exe goes to `C:\Program Files\Domain OS` and the scheduled task `DomainScheduler` starts it at logon. It runs only on Domain OS; on other Windows the window shows a lock screen and changes nothing.

Its main job is **Game threads**: while a game of the list runs, the game's own threads get the priorities of its profile's rules. The aim is steadier frame times (1% and 0.1% lows, p99 frame time), not a higher average FPS. Since 2.1.0 Toolbox never lowers Windows or background programs. Everything else is a separate tool that acts only when you use it. Only documented Windows APIs are used: no kernel driver, no DLL injection, no hooks, no memory patching.

The window: the list of tools at the left (all, favourites or recent), the open tool at the right, the sections as tabs in the header, search with Ctrl+K. The start page shows the state of Game threads with the buttons Turn on and Undo everything. **Parameters** (the button next to the search) holds the language, updates, the settings file, the switch **Moving background** and **Factory reset**. The tray icon opens a small panel with the Game threads switch and Open / Undo everything / Exit.

## Where settings are stored

| Place | What is there |
|---|---|
| `HKCU\Software\DomainScheduler` | Window preferences and user choices: language, window position, favourites, the game list (`WatchList`), the Game threads switch (`GameThreadsOn`), Game mask and Process affinity (`GameSetsOn`, `GameSetsMask`, `GameAffOn`, `GameAffMask`), the anti-cheat switches, the cores of the Programs tool (subkey `Affinity`) |
| `HKLM\SOFTWARE\Domain OS\Toolbox` | Values that make the program act by itself with administrator rights: feature flags (subkey `Flags`), the GPU overclock applied at start, one-shot markers. Administrators only |
| `%ProgramData%\Domain OS Toolbox` | State folder: edited game profiles (`games.json`), GPU profiles, the backups of device, registry, NVIDIA, core reserve and autostart changes, the crash-safe session file (`session.json`), the device boot guard, saved Toolbox profiles, the log (`log.txt`), update downloads. Only SYSTEM and Administrators can write to it |
| Task Scheduler | The task `DomainScheduler` (autostart) |

**Parameters > Factory reset** puts back what the program changed and then removes all of the above: it restores a crashed session, the undervolt, the NVIDIA driver settings, the core reserve, the System changes, the deleted autostart entries and the device interrupt changes, deletes the task, both registry keys and the state folder (files whose values could not be put back are kept), and closes the program. It is refused while a game runs.

## Putting things back

- In-memory changes (thread and process priorities, masks, affinity) go back when the game closes, when Game threads is turned off and when Toolbox exits. After a crash the next start restores them from the session file.
- [Put everything back](kb:toolbox/put-everything-back) returns all in-memory changes at once and switches Game threads off.
- Tools that write to Windows (Interrupts, Core reserve, System changes, Autostart, NVIDIA driver, Graphics card) each have their own way back, and Factory reset returns them together.

## The tools

| No. | Tool | Area | Acts |
|---|---|---|---|
| 1 | [Game threads](kb:toolbox/game-threads) | optimization | While a game runs |
| 3 | [Game profile](kb:toolbox/game-profile) | optimization | While a game runs |
| 4 | [Thread rules](kb:toolbox/thread-rules) | optimization | While a game runs |
| 5 | [Game mask](kb:toolbox/game-mask) | cores | While a game runs |
| 6 | [Process affinity](kb:toolbox/process-affinity) | cores | While a game runs |
| 7 | [Programs](kb:toolbox/programs) | cores | While a game runs |
| 8 | [Interrupts](kb:toolbox/interrupts) | cores | By a button |
| 9 | [Core reserve](kb:toolbox/core-reserve) | cores | After a restart |
| 10 | [CPU topology](kb:toolbox/cpu-topology) | cores | Display only |
| 11 | [Update cache](kb:toolbox/update-cache) | cleanup | By a button |
| 12 | [Temporary files](kb:toolbox/temporary-files) | cleanup | By a button |
| 13 | [Error reports](kb:toolbox/error-reports) | cleanup | By a button |
| 14 | [Program caches](kb:toolbox/program-caches) | cleanup | By a button |
| 15 | [Shader caches](kb:toolbox/shader-caches) | cleanup | By a button |
| 16 | [Recycle bin](kb:toolbox/recycle-bin) | cleanup | By a button |
| 17 | [Power plan](kb:toolbox/power-plan) | system | Always |
| 18 | [Graphics card](kb:toolbox/graphics-card) | graphics | Always |
| 24 | [NVIDIA driver](kb:toolbox/nvidia-driver) | graphics | Always |
| 19 | [System changes](kb:toolbox/system-changes) | system | Always |
| 20 | [Autostart](kb:toolbox/autostart) | system | By a button |
| 21 | [Profiles](kb:toolbox/profiles) | profiles | By a button |
| 22 | [Action journal](kb:toolbox/action-journal) | journal | Display only |
| 23 | [Put everything back](kb:toolbox/put-everything-back) | journal | By a button |

Number 2 is not used: the System threads tool (lowering background threads) was removed. The order above is the order of the list in the app.
