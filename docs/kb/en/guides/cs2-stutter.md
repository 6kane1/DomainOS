---
id: cs2-stutter
title: CS2 stutters and microstutters
section: guides
order: 10
summary: Why CS2 stutters at a high frame rate, which of the four sources is yours and what Windows can fix.
sources: [https://domainos.dev/guide-cs2-stutter.html]
---
## Average FPS is not the problem

Average FPS in CS2 can be 700 and more and the game still stutters. The average is not the problem: single long frames are. At 240 Hz the screen refreshes every 4.2 ms. As long as frames fit into that time, motion is smooth. A frame that took longer than one or two refreshes is a stutter you can see.

## Four sources of stutters

1. **The graphics card is at 100%.** Frames queue up and the frame time starts to jump. A sign: GPU load near 100% and stutters in heavy scenes (smoke, explosions, many players).
2. **The game itself.** Asset streaming, shader compilation after a driver update, engine pauses. Windows tuning cannot fix this.
3. **A game thread did not get a core.** The thread is ready to run, but the core is busy with another program or a driver. These waits are measured in microseconds, and the longest can lengthen a frame. More in [DPC latency and interrupts](kb:guides/dpc-latency).
4. **Background programs.** A browser, launchers and overlays that wake up during the match and take a core.

The causes differ and so do the fixes. So: measure first, change things after.

## How to find your cause

DomainSchedTest, the project's benchmark tool, makes several runs in a row and one table with means and ranges. It is provided by the owner during tuning sessions; the rules of a fair comparison are in [Measure it yourself](kb:guides/measure-yourself).

Look at three numbers: the 1% low and 0.1% low, the longest frame, and the game threads' waits. If the waits are short but you still see stutters, the cause is the graphics card or the game, not Windows.

## What Domain OS does, and what it does not

The Domain OS playbook removes what wakes up during a game and changes nothing without a description. Every change can be undone. Toolbox sets the priorities of the game's own threads by rules on thread names (CS2 has a factory profile) and puts them back when the game closes. It does not lower background programs and does not move threads to other cores by itself. See [Game threads](kb:toolbox/game-threads).

Preferred cores are not part of the factory profile: on the developer's PC (Ryzen 7 7800X3D, RTX 5060, CS2 deathmatch, 3 runs per variant, 15 December 2026) no set of such hints beat no hints, see [Preferred core hints in CS2](kb:research/cs2-preferred-core).

What Domain OS will not do: speed up a graphics card that already runs at 100%, or fix the engine's own pauses. If a measurement shows exactly that, we will say so.

Questions and your own measurements: the project Discord.
