---
id: game-threads
title: Game threads
section: toolbox
area: optimization
order: 1
summary: The switch of the thread optimizer, which gives the threads of a running game from the list the priorities of its profile's rules.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/README.md, toolbox/core/src/ffi/hub.rs, toolbox/core/src/auto/controller.rs, toolbox/core/src/auto/games.rs]
---
## What it does

The main switch of Toolbox (**Turn on** / **Turn off**, also in the tray panel). While it is on and a game of the list runs, Toolbox applies the game's profile: the process part from [Game profile](kb:toolbox/game-profile) and the thread rules from [Thread rules](kb:toolbox/thread-rules). The rules are applied again every 2 seconds in the first two minutes of a game and after any change of the settings, then every 10 seconds, so new threads are picked up.

- `cs2.exe` is on the list with a factory profile. Other games are added in Game profile and start with no rules.
- Only the game's own threads are changed. Windows and background programs are never lowered.
- System-critical processes, anti-cheat processes and games under a kernel anti-cheat are not opened; the only exceptions are the Easy Anti-Cheat games and VALORANT after you allow them with the switches in [Game profile](kb:toolbox/game-profile). CS2 under FACEIT is handled, CS2 under ESEA is not. When a game is not handled, the reason is shown under the switch.
- [Game mask](kb:toolbox/game-mask) and [Process affinity](kb:toolbox/process-affinity) act only while Game threads is on.

## What it writes

- Thread priorities, priority boost and the process values of the profile: in the game process, in memory only. Nothing of this is written to the registry; the one exception is the start class of VALORANT and Fortnite, see [Game profile](kb:toolbox/game-profile).
- `HKCU\Software\DomainScheduler`, value `GameThreadsOn`: the switch state, so it is the same after a restart of Windows or an update. A new PC starts with it off.
- `%ProgramData%\Domain OS Toolbox\session.json`: the original values of what was changed, so that after a crash the next start restores them.
- Lines in the [Action journal](kb:toolbox/action-journal).

## How to put it back

- **Turn off**: the game's threads get their own values back.
- Closing the game or exiting Toolbox puts everything back as well.
- [Put everything back](kb:toolbox/put-everything-back) returns all values at once and switches Game threads off.
- After a crash of Toolbox or Windows the next start restores what was changed from the session file.

## When you do not need it

When your lows do not improve in your own measurement: record 1% low, 0.1% low and p99 frame time in a repeatable scene, the same number of runs with it off and on, and compare. If the GPU is the bottleneck, CPU scheduling has little to change. A difference of a few percent is noise. Games other than CS2 need rules you write and measure yourself.
