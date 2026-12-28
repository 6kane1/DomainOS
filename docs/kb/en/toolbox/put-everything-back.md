---
id: put-everything-back
title: Put everything back
section: toolbox
area: journal
order: 23
summary: Puts back everything Toolbox changed in running programs and switches Game threads off.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/ffi/pages/mod.rs, toolbox/core/src/auto/controller.rs, toolbox/core/src/system/maintenance.rs, toolbox/README.md]
---
## What it does

One button (also **Undo everything** on the start page and in the tray panel) that:

- puts back every value Toolbox changed in running programs: thread and process priorities of the game, the game mask and affinity, the cores of the [Programs](kb:toolbox/programs) list;
- switches [Game threads](kb:toolbox/game-threads) off;
- puts the NVIDIA undervolt mode back to stock;
- switches off the permissions for Easy Anti-Cheat games and VALORANT.

## What it writes

- `HKCU\Software\DomainScheduler`: `EacGames` and `VanguardGames` = false; `GameThreadsOn` is removed, so the next start of Toolbox changes nothing either.
- `%ProgramData%\Domain OS Toolbox\session.json`: marked clean when every value went back. A value that could not be put back stays saved and is restored at the next start.
- The graphics card: the undervolt clock lock and offsets back to stock.

## How to put it back

Turn Game threads on again and set the two anti-cheat permissions again in [Game profile](kb:toolbox/game-profile) if you need them.

Windows settings written by other tools are not returned by this button: [System changes](kb:toolbox/system-changes), [Core reserve](kb:toolbox/core-reserve), [Interrupts](kb:toolbox/interrupts), [NVIDIA driver](kb:toolbox/nvidia-driver) and deleted [Autostart](kb:toolbox/autostart) entries each have their own way back, and **Factory reset** in Parameters returns them together.

## When you do not need it

When Game threads is off and no game runs: then nothing is changed in running programs.
