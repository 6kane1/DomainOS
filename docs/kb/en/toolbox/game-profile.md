---
id: game-profile
title: Game profile
section: toolbox
area: optimization
order: 3
summary: The list of games and the process part of each game's profile, that is process class, disk and memory priority, power saving and priority boost.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/ffi/pages/opt.rs, toolbox/core/src/auto/games.rs, toolbox/README.md]
---
## What it does

Chooses which games Toolbox handles and what it sets on the game process while [Game threads](kb:toolbox/game-threads) is on.

- **Games**: `cs2.exe` is on the list by default. Games found in the records of Steam, Epic, GOG, EA, Ubisoft, Battle.net, Riot and Xbox can be ticked; any program can be added by its file name (**Add a game**). A ticked game starts with an empty profile: its threads are not changed until you add rules.
- **Process**: Process class (Do not change, Above normal, Normal, Below normal, Idle; High is not offered), Disk priority, Memory priority, Power saving (EcoQoS: Off, As Windows decides, On) and Priority boost (As in Windows, Always on, Off).
- The factory profile of `cs2.exe` keeps class, disk and memory priority at the Windows defaults, switches power saving off and leaves the priority boost as Windows has it. A game without a factory profile has "Do not change" for class, disk and memory priority and power saving off.
- **Easy Anti-Cheat games** and **VALORANT (Riot Vanguard)**: two switches, off by default, each with its own warning. Off, the running Fortnite, Apex Legends, Rust, Elden Ring, Fall Guys, The Finals and VALORANT are never opened or changed. Neither Epic nor Riot approved this; the account can be banned, with Vanguard also the PC. On, such a game can be ticked; while its profile is not edited it gets only [Game mask](kb:toolbox/game-mask) and [Process affinity](kb:toolbox/process-affinity), its memory is not read and it is opened once a minute at most. Games under other kernel anti-cheats (for example BattlEye, Ricochet) have no switch and are never changed.
- **VALORANT and Fortnite, class at start**: their factory profile has the Above normal class. Windows itself gives it to the process at start through a registry value; Toolbox does not open the game for it. This does not depend on the two switches.

## What it writes

- `HKCU\Software\DomainScheduler`, value `WatchList`: the game list.
- `%ProgramData%\Domain OS Toolbox\games.json`: a profile you edited (marked "own"). Factory and empty profiles are not stored.
- `HKCU\Software\DomainScheduler`, values `EacGames`, `EacConfirmed`, `VanguardGames`, `VanguardConfirmed`: the anti-cheat switches.
- `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\<exe>\PerfOptions`, value `CpuPriorityClass` = 6 (Above normal) for `VALORANT-Win64-Shipping.exe` and `FortniteClient-Win64-Shipping.exe`. A value that Toolbox did not write is left alone.
- The other process values are set on the running game in memory only.

## How to put it back

- **Reset to the factory profile** removes the stored copy of an edited profile.
- **Remove** takes a game off the list.
- The class at start of VALORANT and Fortnite: set Process class to Do not change in the profile of the game; Factory reset in Parameters removes it too.
- The process values go back when the game closes, when Game threads is turned off, and with [Put everything back](kb:toolbox/put-everything-back), which also switches the two anti-cheat permissions off.

## When you do not need it

When you play only CS2 and keep its factory profile. The process values rarely matter more than the thread rules; change them one at a time and measure.
