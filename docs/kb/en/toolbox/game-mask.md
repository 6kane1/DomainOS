---
id: game-mask
title: Game mask
section: toolbox
area: cores
order: 5
summary: Processor sets for the game, so Windows prefers the chosen cores for it while the game and its anti-cheat can still use others.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/ffi/pages/opt.rs, toolbox/core/src/topo/game_mask.rs, toolbox/README.md]
---
## What it does

A soft limit: the game process gets a default CPU set, so Windows schedules its threads on the chosen cores first. Threads can still run elsewhere when needed. Off by default.

- Base to start from: All cores, One thread per core, Without core 0, Without cores with interrupts (cores where a device's interrupts are pinned). Single cores are toggled in the grid.
- Checks shown: the game keeps at least one thread, and Windows keeps at least two threads for itself.
- Set when the game starts and again every 2 seconds in the first two minutes, then every 10 seconds; put back when the game closes. Acts only while [Game threads](kb:toolbox/game-threads) is on; otherwise the tool says "Waits for Game threads".
- An Easy Anti-Cheat game or VALORANT allowed with its switch in [Game profile](kb:toolbox/game-profile) gets only this tool and [Process affinity](kb:toolbox/process-affinity) while its profile is not edited: no thread rules and no process values, and at most once a minute.

## What it writes

- `HKCU\Software\DomainScheduler`, values `GameSetsOn` and `GameSetsMask` (hex mask).
- The CPU set of the game process: in memory only.

## How to put it back

- Switch **Prefer these cores for the game** off, or **Reset** the grid to all cores and apply.
- The game's CPU set goes back when the game closes, when Game threads is off, when Toolbox exits, and with [Put everything back](kb:toolbox/put-everything-back).

## When you do not need it

On a single-die processor with no split between cores, or when you have not measured a difference. It is meant for processors with a checked split (two-die X3D, Intel hybrid) and for keeping the game off a core you pinned interrupts to.
