---
id: mouse-path-dwm
title: The mouse path from USB to CS2
section: research
order: 60
summary: Which steps a mouse event takes on Windows 11 26H2 before CS2 reads it, how long each takes, and what sharing a core with the GPU does to it.
sources: ["research notes MYSH-ot-USB-do-igry-2026-12-13.txt (not published)", "author's measurement notes (not published)"]
---
## Question

How long does a mouse event take from the USB interrupt to the game's input thread, and does it matter which core serves the USB controller?

## Method

- Two WPR recordings of 27 s each (11.12.2026), about 14 000 to 15 000 mouse events each. Windows 11 26H2, kernel 26300.10248, Ryzen 7 7800X3D, RTX 5060, CS2.
- Recording 1: mouse controller served by CPU 0. Recording 2: mouse controller on CPU 14 together with the GPU.
- Code read: win32kbase.sys, dwmcore.dll.
- 13.12.2026: a third layout with the mouse controller on CPU 10.

## Numbers

The path: USB controller interrupt, USB and mouse driver DPC (Wdf01000), DWM Kernel Sensor Thread (dwm.exe, priority 16), the game's input thread SDLRawInput (priority 15).

| Step, us | CPU 0 p50 | CPU 0 p99 | CPU 14 with GPU p50 | CPU 14 with GPU p99 |
|---|---|---|---|---|
| Interrupt to driver start | 1.4 | 2.7 | 1.5 | 65.0 |
| Driver to DWM thread wake | 4.7 | 7.4 | 5.2 | 35.1 |
| DWM waits for a core | 2.1 | 10.3 | 2.2 | 7.3 |
| DWM runs, wakes the game thread | 15.8 | 32.7 | 16.1 | 25.7 |
| Game thread waits for a core | 2.2 | 3.6 | 2.2 | 3.7 |
| Total | 26.7 | 52.6 | 28.4 | 107.1 |

- Total p90: 31.9 us on CPU 0, 49.1 us on CPU 14. Maximum: 673 and 181 us.
- Mouse controller on CPU 10 (13.12): total p50 27 us, p99 65 to 75 us; the DWM sensor thread is what waits.
- The game's input thread wakes 860 to 890 times per second; its wait for a core is p99 3.6 to 3.7 us. The Windows raw input thread in csrss wakes only 32 times per second during the game.

## Verdict

- On Windows 11 26H2 mouse input goes through dwm.exe. Ending dwm or lowering its priority delays the mouse.
- A mouse controller on the same core as the GPU interrupts doubles the p99 of the path (107 us against 53 us): the mouse event queues behind GPU DPCs.
- The median does not depend on the core (about 27 to 28 us). Only the tail does.
- `RawMouseThrottle*` values only limit background programs and do not speed up the game. `MouseDataQueueSize` is a placebo.

## Limits

- One recording per variant, so the comparison is preliminary.
- Not measured: time inside the mouse, USB polling (up to 1 ms at 1000 Hz) and the path from SDLRawInput to the frame. These are larger than everything above.
- On this PC CPU 15 carries the GPU driver thread (the busiest game core), so it is no place for the mouse controller either. Which core is free depends on the PC; check your own before moving anything. See [Interrupts by hand](kb:guides/interrupts-by-hand).
