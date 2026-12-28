---
id: cs2-tick-64hz
title: CS2 slow frames and the 64 Hz tick
section: research
order: 30
summary: Why the slowest CS2 frames follow the game's 64 Hz tick and whether Windows tuning can shorten that work.
sources: ["research notes CS2-takt-i-komponenty-2026-12-13.txt (not published)", "author's measurement notes (not published)"]
---
## Question

The 1% low in CS2 hardly moved with any Windows setting. Are the slow frames random, or tied to something inside the game?

## Method

- PC: Ryzen 7 7800X3D, RTX 5060, Windows 11 26H2 (kernel 26300.10248).
- 15 DomainSchedTest runs (13.12.2026): the time of every frame longer than 1.4x the median was tested for a period.
- Two WPR kernel recordings of 27 s each (11.12.2026): what each thread does around the tick, and how long the main thread waits for a core.
- One VProf benchmark report from the CS2 console on the FPS Benchmark map (11.12.2026, local server, one run).

## Numbers

| Measure | Value |
|---|---|
| Period of the slow frames | 64.00 Hz in all 15 runs (fit R 0.55 to 0.91, noise 0.03 to 0.04) |
| Share of all frames in a quarter-tick window | 23% |
| Share of the worst 1% in that window | 86% |
| Share of the worst 0.1% in that window | 45% |
| Mean 1% low, all frames / outside the window | 395 / 482 FPS |
| Extra serial MainThrd work at the tick | 0.32 to 0.39 ms |
| GlobPool work per 0.49 ms slice, normal / at the tick | 1.48 / 0.96 ms |
| GPU driver thread work per slice, normal / at the tick | 0.31 / 0.20 ms |
| MainThrd wait for a core at the tick | p50 1.9 us, p99 3.5 to 3.6 us, max 36 to 45 us (same outside the tick) |
| Sibling logical CPU busy, at the tick / outside | 12 to 14% / 17 to 21% |

VProf, FPS Benchmark map, local server:

| Measure | Value |
|---|---|
| FPS / P1 | 789.3 / 331.9 |
| Frame average / P99 | 1.27 / 3.01 ms |
| Frames with a tick | 7655 of 94433 (8.1%) |
| Server Simulation per tick | 1.00 ms |
| UserCommands / ClientSimulateTick / Networking per tick | 0.26 / 0.25 / 0.17 ms |

## Verdict

- The slowest CS2 frames are the frames in which the 64 Hz tick runs. The tick is serial work of the main thread; for about 1 ms the worker threads and the GPU driver thread have little to do.
- Windows adds nothing measurable there: the main thread waits for a core no longer at the tick than outside it. Thread priority, core masks and interrupt placement cannot shorten serial game work.
- Only single-core speed and memory speed can shorten it. How much was not measured.
- On a local server (bots, the benchmark map) the server simulation runs in the same process and is the biggest part of the tick. An online server removes that part.
- The console variable `cl_interp_parallel` found in the game code is not available to players.

## Limits

- One PC. The 482 FPS outside the window is a ceiling, not a promise: the phase was fitted on the same slow frames.
- Which runs were bot games and which were online was not recorded; the DomainSchedTest runs look like online play (inference).
- The small unnamed game thread that wakes twice per tick is assumed to be networking; not confirmed.
