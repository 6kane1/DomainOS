---
id: thread-waits
title: What gets in the way of game threads
section: guides
order: 50
summary: How a Windows Performance Recorder recording, a DomainSchedTest report and a check in MXA show who held the core while a game thread waited.
sources: [https://domainos.dev/guide-thread-waits.html]
---
## The method

When a game stutters you want to know who is to blame: the game, a driver, Windows or another program. Here is the method the author of the project uses.

### 1. Recording

Windows Performance Recorder with the profile `DomainOS-Scheduler-Frames.wprp` records context switches, ReadyThread, DPCs, interrupts and DirectX frames. The game is not opened or touched, which matters for anti-cheats.

### 2. The first 5 seconds are left out

Starting the recording itself holds threads up for a moment. In MXA (Media eXperience Analyzer, Microsoft) this shows as tall bars at the left edge of the chart, and they do not go into the report.

### 3. The DomainSchedTest report

For every wait over 20 us the report says which thread waited (by name, for example `MainThrd` or `GlobPool`), its priority, on which core, who held the core (thread, program, priority and for how long), whether a DPC ran there and of which driver, and which cores were free at that moment. It also lists the game's busiest threads and the cores it ran on.

### 4. The check in MXA

The author opens the same file in MXA: every wait is visible on the chart, so you can make sure the report does not lie.

## What it has found so far

- The graphics driver on one logical CPU in CS2, see [Why CS2 stutters](kb:guides/cs2-death-stutter).
- What is left after the mask: the network driver tcpip.sys on various cores about every half second, USB on core 12 about 1000 times a second (mouse polling), and the game's own threads. Closing a network routing program did not remove the network waits.
- In Fortnite and VALORANT the game itself gives the main thread priority 16, higher than Toolbox can set, so changing its priority there is pointless.
- The report marks stutters that match a wait. In these measurements there were almost none.

DomainSchedTest is provided by the owner during tuning sessions. The commands and the rules of a fair comparison are in [Measure it yourself](kb:guides/measure-yourself).
