---
id: ideal-processor-experiment
title: Ideal processor fix for a misplaced CS2 worker
section: research
order: 80
summary: Whether moving the ideal processor of a CS2 worker that a core mask leaves on the main thread's core makes frames better.
sources: ["author's measurement notes (not published)", "research notes PLANIROVSHCHIK-status-2026-12-12.txt (not published)"]
---
## Question

With the Toolbox game mask (CPU Sets without the GPU interrupt CPU), one CS2 worker thread kept landing on the main thread's core. Does giving it an ideal processor inside the mask help?

## Method

- 13 and 14.12.2026. PC: Ryzen 7 7800X3D, RTX 5060, Windows 11 26H2, CS2 deathmatch, game mask without CPU 14.
- A WPR trace and the kernel code (KiSelectIdleProcessor) were read to see where waking threads land.
- A small test program, then a test Toolbox switch, moved a busy thread whose ideal processor lay outside the mask to one inside it, once.
- Two launches of CS2, each with 3 runs off and 3 runs on (14 to 19 s each), DomainSchedTest. Then one series without the mask (a "soft reservation": no mask, no hints on CPU 14).

## Numbers

What the trace showed:

- A waking thread gets its ideal CPU only when the whole physical core is idle. MainThrd (ideal CPU 0) lands there in 93% of wake-ups when the core is free.
- One `GlobPool` worker had ideal CPU 14. CPU 14 was closed by the mask, Windows does not pick a new ideal for CPU Sets, and the search goes on to 15, 0, 1, so this worker landed on the main thread's core.
- MainThrd returned to its own physical core in 71% of wake-ups and ran beside a busy sibling 19% of its time.

Runs (average FPS, 1% low, 0.1% low, frame-to-frame jitter in ms):

| Series | Off | On |
|---|---|---|
| Launch 1 (00:07) | 816 / 484 / 327 / 0.173 | 812 / 511 / 353 / 0.152 |
| Launch 2 (01:06) | 857 / 501 / 305 / 0.165 | 802 / 472 / 311 / 0.176 |
| Both, 6 and 6 runs | 837 / 493 / 316 / 0.169 | 807 / 491 / 332 / 0.164 |
| Worst 0.1% mean with death pairs removed | 291 | 327 |

The switch worked technically: the game's share of switch-ins on CPU 1 fell from 5.4 to 3.1%.

No mask with hints kept off CPU 14: 827 / 485 / 298 / 0.174, game waits over 20 us 143 per second (with the mask: about 5), two thirds of them on CPU 14.

## Verdict

- No proven effect. The jitter gain of the first launch did not repeat in the second. The +12% in the cleaned worst 0.1% is a metric chosen after the fact, and the switch always ran second.
- The "soft reservation" without a mask failed: Windows still put game threads on CPU 14 while other CPUs were idle. The mask stays.
- The test switch was removed from Toolbox. The topic is closed.
- Side fact from the kernel: any SetThreadIdealProcessor call sets a thread flag that stops the kernel's own rebalancing of that thread, and writing the old value back does not clear it. Tools that hint ideal processors change the scheduler's behaviour even when they "restore" the value.

## Limits

- One PC with one L3. On a CPU with two L3 dies the misplacement and its cost can differ.
- 6 and 6 runs over two launches; the order (off first) was not reversed in an uncapped run.
- A series with a driver frame limiter on gave no information about the switch (see [Frame caps in CS2](kb:research/cs2-frame-cap)).
