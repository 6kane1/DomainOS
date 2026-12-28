---
id: process-affinity
title: Process affinity
section: toolbox
area: cores
order: 6
summary: Hard affinity for the game, so it cannot run on cores outside the chosen ones.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/ffi/pages/opt.rs, toolbox/README.md]
---
## What it does

Sets the affinity mask of the game process: its threads run only on the chosen cores. Unlike [Game mask](kb:toolbox/game-mask), this is a hard limit. Off by default.

- Same grid and bases as Game mask: All cores, One thread per core, Without core 0, Without cores with interrupts.
- Checks: at least one thread for the game, Windows keeps at least two threads to itself.
- Set when the game starts and again every 2 seconds in the first two minutes, then every 10 seconds; put back when the game closes. Acts only while [Game threads](kb:toolbox/game-threads) is on.
- Also applied to an Easy Anti-Cheat game or VALORANT allowed in [Game profile](kb:toolbox/game-profile), at most once a minute.

## What it writes

- `HKCU\Software\DomainScheduler`, values `GameAffOn` and `GameAffMask` (hex mask).
- The affinity of the game process: in memory only.

## How to put it back

- Switch **Keep the game on these cores** off.
- The affinity goes back when the game closes, when Game threads is off, when Toolbox exits, and with [Put everything back](kb:toolbox/put-everything-back).

## When you do not need it

In most cases. A hard mask takes cores away from the game and its helper threads; too small a mask makes frame times worse. Use it only when a measurement shows a gain over the soft Game mask.
