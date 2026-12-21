---
id: profiles
title: Profiles
section: toolbox
area: profiles
order: 21
summary: Named snapshots of the Toolbox settings, saved in the app, written to a file in Downloads and read back.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/system/snapshots.rs, toolbox/core/src/ffi/pages/opt.rs]
---
## What it does

**Save a profile** stores the Toolbox settings as they are now under a name. A saved profile can be applied (**Apply**), written to a file (**To a file**) or deleted. Profile files that lie in Downloads are listed under **From a file** and can be imported.

A profile holds only Toolbox settings: the game list with the edited profiles and rules, the game mask and affinity, the programs with their cores, and the favourites. Nothing of Windows is in it. Up to 20 profiles are kept, one per name. A profile is not applied while a game runs.

For all Toolbox settings in one file (to move them to another PC, with a preview and Undo import), use **Settings file** in Parameters.

## What it writes

- `%ProgramData%\Domain OS Toolbox\snapshots.json`: the saved profiles.
- To a file: `Toolbox-settings-<name>.json` in Downloads; an existing file is never overwritten.
- Apply: the values `WatchList`, `GameSetsOn`, `GameSetsMask`, `GameAffOn`, `GameAffMask`, `LiveIrq`, `ToolsFav` (and the keys of the removed System threads tool) in `HKCU\Software\DomainScheduler`, the subkey `Affinity` (replaced as a whole), and the game profiles in `games.json`.

## How to put it back

Applying a profile replaces the current settings; no automatic copy of them is made. Save the current settings as a profile first, then apply that one to go back.

## When you do not need it

When you use one set of settings. It helps when you switch between setups or share one with another user.
