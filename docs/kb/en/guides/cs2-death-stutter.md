---
id: cs2-death-stutter
title: Why CS2 stutters, measured frame by frame
section: guides
order: 40
summary: "The author's measurements on a Ryzen 7 7800X3D, checked in MXA: the graphics driver on one core, a mask without it, stutters at death and respawn, an FPS cap."
sources: [https://domainos.dev/guide-cs2-death-stutter.html]
---
## Who measured and how

The author of the project ran a series of measurements on their own PC: Ryzen 7 7800X3D (8 cores, 16 logical CPUs, one die with 96 MB of cache), RTX 5060, Windows 11 26H2, Domain OS, CS2 in Deathmatch. Two independent tools were used:

- **MXA** (Media eXperience Analyzer, Microsoft). Its ReadyThread Wait Latency chart shows how long each thread waited for a free core, to the nanosecond. The author checked everything against it by hand.
- **DomainSchedTest.** The project's tool reads the same Windows kernel events (context switches, ReadyThread, DPCs and interrupts) and computes the statistics: wait percentiles, causes, thread names, frames.

First the tools were checked against each other. Of 56 labelled values on the MXA chart, 54 matched DomainSchedTest exactly. A live DomainSchedTest recording and a Windows Performance Recorder recording of the same moment gave 4650 and 4665 waits, with no lost events.

## What a thread wait is

A game thread wakes up and is ready to run, but the core is busy or asleep. The time from the ready signal to running is the wait. It is usually about 2 microseconds. Over 50 or 100 us the thread is late and the frame may come out longer.

## Finding 1: the long waits come from the graphics driver on one logical CPU

In 90 seconds of play, CS2 threads waited longer than 0.1 ms 730 to 915 times. Almost all of these waits were on logical CPU 14, and a DPC of the graphics driver nvlddmkm.sys was running there at that moment. Windows had put the graphics interrupts on that core, and the game kept landing under them.

## Finding 2: a mask without that core removes the waits almost completely

Toolbox has a game mask: Windows offers the game only the chosen cores but does not forbid the others outright. Five variants were tried.

| Mask | Waits over 0.1 ms | Result |
|---|---|---|
| No mask | 730 to 915 per 90 s | the driver gets in the way |
| Without logical CPU 14 | 4 per 150 s | the best one |
| Without 14 and 15 (a whole core) | 25 per 75 s | too tight for the game |
| Without 12 and 14 | 12 per 75 s | too tight |
| Without 12, 13, 14, 15 | 440 per 30 s, up to 0.58 ms | clearly worse |

Why removing more cores is worse: CS2 has more than 15 active threads with the same priority. With fewer cores they wait for each other more often, and those waits are longer than the driver's. A hard affinity on top of the mask added nothing.

## Finding 3: the waits were not the cause of the stutters

The waits dropped by a factor of hundreds, but FPS and stutters did not change: 678 to 731 FPS in the same conditions, and the game itself varied more between runs than the mask changed. 0.08 ms in one thread does not lengthen a frame of 1.4 ms: the work runs in parallel in other threads.

## Finding 4: big stutters come in pairs about 0.6 seconds apart

Every frame time in 62 runs of one day was checked. Of 334 stutters longer than 5.5 ms, 306 had a partner 0.55 to 0.65 seconds away. If the stutters were random, about 15 would have one. The pairs were there with and without the mask and with and without an FPS cap, so settings are not their cause.

The check: on an empty map without bots there was not one stutter in 30 seconds, the longest frame 2.0 ms, zero waits over 0.1 ms. The same map with the `kill` command every 5 seconds: 8 stutters, exactly 4 pairs 1.0 second apart. The first, 4.0 to 4.9 ms, at the moment of death, the second, 6.7 to 7.1 ms, at respawn. In Deathmatch the pairs are 0.6 seconds apart, probably because respawn is quicker there. That part is an assumption: death and respawn as the cause are proven, the respawn delay in Deathmatch was not measured separately.

## Finding 5: a 500 FPS cap makes frames less even

| | 500 FPS | 500 FPS | No cap | No cap |
|---|---|---|---|---|
| FPS | 496 | 497 | 764 | 693 |
| Frames over 3 ms | 125 | 73 | 12 | 23 |
| Change between frames | 0.48 ms | 0.42 ms | 0.15 ms | 0.15 ms |

On this PC both uncapped recordings are better on every number.

## What it means

Driver waits can be removed with a mask, but the game may not become smoother. The big stutters in Deathmatch come from death and respawn inside CS2, and Windows cannot fix them. This is one PC, others differ. The rules of a fair comparison are in [Measure it yourself](kb:guides/measure-yourself). Later measurements: [Visible CS2 hitches in deathmatch](kb:research/cs2-death-respawn-hitches) and [Frame caps in CS2](kb:research/cs2-frame-cap).
