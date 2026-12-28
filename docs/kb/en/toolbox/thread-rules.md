---
id: thread-rules
title: Thread rules
section: toolbox
area: optimization
order: 4
summary: The thread rules of the game's profile, applied top-down; the first rule that fits a thread wins.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/ffi/pages/opt.rs, toolbox/core/src/auto/games.rs, toolbox/README.md]
---
## What it does

Shows and edits the rules of the selected game. A rule finds threads by **thread name** or by **module** with a pattern (`*` = any text) and sets:

- Priority: Do not change, Time critical, Highest, Above normal, Normal, Below normal, Lowest, Idle;
- Priority boost of the thread;
- Preferred core (ideal processor), or Do not set;
- Which threads: every matching thread, only the first or only the last.

Rules are applied top-down; the first rule that fits a thread wins. The arrows at the left move a rule up and down, a click on its name switches it off and on. While the game runs, each rule shows how many threads it found and how many refused the priority.

Factory rules of CS2: `MainThrd` Highest, `D3D11RenderThread` and `GlobPool` Above normal, threads of `embree3.dll` and `phonon.dll` Lowest, of `video64.dll` Below normal; no preferred core. A game without a factory profile starts with no rules.

## What it writes

- `%ProgramData%\Domain OS Toolbox\games.json`: the edited rules (the profile is then marked "own").
- Thread priorities, boost and ideal processor are set on the game's threads in memory only, while [Game threads](kb:toolbox/game-threads) is on.

## How to put it back

- **Reset to the factory profile** returns the factory rules (CS2) and removes the stored copy.
- Thread values go back when the game closes, when Game threads is turned off, when Toolbox exits, and with [Put everything back](kb:toolbox/put-everything-back).

## When you do not need it

For CS2 with its factory profile. For other games, write a rule only for a thread you identified and measure with and without it; an unmeasured rule is a guess.
