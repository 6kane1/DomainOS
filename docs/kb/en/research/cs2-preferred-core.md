---
id: cs2-preferred-core
title: Preferred core hints in CS2
section: research
order: 10
summary: Whether setting a preferred core for CS2 threads in Toolbox thread rules makes frames smoother than leaving the choice to Windows.
sources: ["SchedTest report of 15.12.2026 (not published)", "author's measurement notes (not published)", toolbox/README.md]
---
## Question

Toolbox thread rules can give a thread a preferred core. This is the ideal processor: a soft hint to the Windows scheduler, not affinity, so the thread can still run on any other core. Does any set of such hints make CS2 smoother than no hints at all?

## Method

- Date: 15.12.2026, 04:28 to 04:42.
- PC: Ryzen 7 7800X3D (8 cores, 16 logical CPUs, one L3), RTX 5060, Windows 11 build 26300.10253, Domain OS 2.5.1. CS2 with 2x MSAA.
- 15 DomainSchedTest 2.0.1 runs, 3 per variant, all in one deathmatch match (one cs2 process), so every variant ran in the same game launch.
- Five variants:

1. None: no preferred core.
2. 2 and 4: `MainThrd` on CPU 2, `D3D11RenderThread` on CPU 4.
3. 0 and 2: `MainThrd` on CPU 0, render thread on CPU 2.
4. 2, 4 and modules: as variant 2, plus the threads of `embree3.dll` and `phonon.dll` on CPU 13 and `video64.dll` on CPU 1.
5. All: as variant 4, plus the seven `GlobPool` workers on CPU 6, 8, 10, 12, 7, 9, 11.

Average FPS was not used: within one variant it moved by 50 to 90 FPS between runs, more than between variants.

## Numbers

Frame evenness, mean of three runs:

| Variant | Frame time spread, ms | Frame p99.9, ms | Frames over 1.5x median, % | Hitches per second |
|---|---|---|---|---|
| 1. None | 0.233 | 2.92 | 1.95 | 0.70 |
| 2. 2 and 4 | 0.242 | 3.09 | 2.23 | 0.83 |
| 3. 0 and 2 | 0.261 | 3.19 | 2.80 | 1.21 |
| 4. 2, 4, modules | 0.241 | 2.91 | 1.87 | 0.69 |
| 5. All | 0.275 | 3.08 | 2.51 | 0.92 |

Thread waits for a core:

| Variant | cs2 wait p99.9, us | Longest cs2 wait, us | cs2 waits over 20 us per second | of them MainThrd |
|---|---|---|---|---|
| 1. None | 4.2 | 54 | 4.8 | 0.41 |
| 2. 2 and 4 | 4.2 | 50 | 4.0 | 0.60 |
| 3. 0 and 2 | 4.4 | 111 | 5.4 | 0.56 |
| 4. 2, 4, modules | 4.3 | 65 | 3.9 | 0.25 |
| 5. All | 4.4 | 456 | 4.3 | 0.33 |

## Verdict

- No set of hints beat no hints.
- The main thread on CPU 0 was the worst variant: 1.21 hitches per second against 0.70 without hints, the most long frames and the longest waits after variant 5. Windows does much of its own work on CPU 0. Do not put the main thread there.
- Hints for the seven `GlobPool` workers made it worse: the largest frame time spread (0.275 ms against 0.233 ms), more hitches and one wait of 456 us. A likely reason: the workers wake together every frame, and a fixed hint keeps them from taking the first free core.
- Main thread on 2, render on 4 and the modules on 13 and 1 (variant 4) was as good as no hints: the fewest main-thread waits over 20 us (0.25 per second against 0.41), frame numbers within the spread of three runs.
- The p99.9 wait of cs2 threads was 4.2 to 4.4 us in every variant. The scheduler did not keep the game waiting without hints either, so hints had almost nothing to improve.

## Limits

- One PC, one match, 3 runs per variant. Only the results for CPU 0 and for the worker hints are clear; the other differences are small.
- Frame peaks of 12 to 20 ms appeared in all variants alike. They look like own death and respawn in deathmatch, see [Visible CS2 hitches in deathmatch](kb:research/cs2-death-respawn-hitches).
- Earlier the same day one run on the CS2 benchmark map with main 2 and render 4 gave 850 average FPS and 350 P1, against 789 and 330 from an older run. The date of the older run is unknown, and the Windows build and playbook version changed in between, so this is not a comparison.
- On a CPU with two L3 dies or with P and E cores the result can differ; not measured.
