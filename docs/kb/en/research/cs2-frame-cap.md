---
id: cs2-frame-cap
title: Frame caps in CS2
section: research
order: 100
summary: Whether an in-game or driver frame cap just below the uncapped frame rate makes CS2 frames more even on a GPU-bound PC.
sources: [https://6kane1.github.io/DomainOS/guide-cs2-death-stutter.html, "author's measurement notes (not published)"]
---
## Question

A common idea: cap the frame rate a little below what the PC reaches, and frames become more even. Does that hold in CS2 on a GPU-bound PC?

## Method

- PC: Ryzen 7 7800X3D, RTX 5060, Windows 11 26H2, CS2 deathmatch.
- 03.12.2026: in-game cap of 500 FPS against no cap, two recordings each.
- 14.12.2026: NVIDIA driver frame limiter at 600 FPS, six runs in one launch, against uncapped runs 20 minutes earlier in the same launch.
- SchedTest frame statistics.

## Numbers

In-game cap 500 (03.12):

| | 500 FPS | 500 FPS | No cap | No cap |
|---|---|---|---|---|
| FPS | 496 | 497 | 764 | 693 |
| Frames over 3 ms | 125 | 73 | 12 | 23 |
| Change between frames | 0.48 ms | 0.42 ms | 0.15 ms | 0.15 ms |

Driver limiter 600 (14.12):

| | Driver limiter 600 | No cap |
|---|---|---|
| FPS | 594 | 832 |
| 1% low | 385 | 486 |
| 0.1% low | 279 | 308 |
| Frame-to-frame jitter | 0.354 ms | 0.171 ms |

With the driver limiter only 40% of frames were within 5% of the 1.667 ms target.

## Verdict

Both caps made frames less even on this PC, on every number. Run CS2 uncapped here.

## Limits

- One PC, GPU-bound in normal frames. A PC whose frame rate swings far above the monitor refresh, or a CPU-bound PC, was not measured.
- The two cap tests were on different days with different counts of runs.
