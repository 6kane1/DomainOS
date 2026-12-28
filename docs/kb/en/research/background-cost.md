---
id: background-cost
title: What the background costs CS2
section: research
order: 70
summary: How much CPU time every non-game component takes during CS2 and how often it actually delays a game thread.
sources: ["research notes third-party-background.txt (not published)", "author's measurement notes (not published)"]
---
## Question

How much do Windows services, the shell, the launcher, the antivirus and other programs take from CS2 during a match, and which of them actually delay game threads?

## Method

- PC: Ryzen 7 7800X3D (16 logical CPUs), RTX 5060, Windows 11 26H2 build 26300, CS2 GPU-bound.
- Four WPR kernel recordings during CS2 (11.12 and 13.12.2026), 0 lost events, the first 5 s left out.
- For every non-game process: CPU time in ms per second, context switches and wake-ups per second, how often it took a core from a ready game thread, and how many game waits over 20 and 50 us fell on a core it held. DPC and ISR time per driver.

## Numbers

CPU time per second of play, four recordings:

| Component | ms per second |
|---|---|
| All non-game threads together | 125 to 152 (under 1% of 16 logical CPUs) |
| dwm | 50.8 |
| System (kernel threads) | 38.4 |
| audiodg | 11.5 |
| svchost (all services) | 9.4 |
| steam | 8.4 |
| Toolbox (DomainScheduler) | 4.9 |
| NVDisplay.Container | 2.5 |
| Defender | 1.5 |
| Search | 0.05 |

Two of the recordings in detail:

| Measure | Value |
|---|---|
| Game CPU time | 4638 and 5022 ms per second (about 5 of 16 logical CPUs) |
| Game thread waits per recording | about 1.7 million |
| Waits over 20 us caused by another process | 3 and 7 per recording |
| Waits over 50 us caused by another process | 1 (audiodg, 1.0 ms, it delayed the game's AudioMixer thread, not the main thread) |
| Game threads preempted | about 1040 to 1100 times per second |
| of them by other processes | about 5 per second (99.5% of preemptions are the game's own threads) |
| Delays of the game over 20 us, all four recordings | about 3 ms in 107 s |

## Verdict

- The background takes almost nothing from CS2 on this PC. Delays caused by other processes are a few per recording.
- There is no Cortana process; the search box (SearchHost with 6 WebView2 children) costs about 0.05 ms per second during a game.
- Of all services, GraphicsPerfSvc took about 8 ms per second, about 90% of the service total. It is started when a program is recognised as a game: dxgi.dll publishes a notification with the process id at the 10th present and every 1000th present, and the service then runs the ETW session GraphicsPerfMonitorSession and counts present statistics. It is not changed by the playbook; the effect of stopping it on frames was not measured.
- Toolbox itself took 4.9 ms per second in these recordings. Since then the rules are checked every 10 s after the first 2 minutes of a game; a test build with this change took 2.01, 1.52 and under 0.51 ms per second, with frames unchanged.

## Limits

- One PC with 8 cores and a light background. On a PC with fewer cores or a heavy background (browser with video, many launchers) the numbers will be higher.
- A kernel trace does not show work inside drivers that does not appear as a thread, DPC or interrupt.
- The GraphicsPerfSvc trigger was read in part of the code, not all of it.
