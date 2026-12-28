---
id: expectations
title: What to expect from performance
section: start
order: 46
summary: Not every PC gets more FPS. Where Domain OS and Toolbox help, where they cannot, and how to check on your own PC.
sources: [README.md]
---
## What changes and what does not

Domain OS removes background load from Windows; Toolbox sets the priorities of the game's own threads. The effect depends on the hardware and the game.

- **The graphics card is the limit** (GPU load 95-100%): average FPS barely changes, because Windows and the processor are not what holds it back.
- **What can improve:** the 1% and 0.1% low and the number of stutters. Some PCs show no difference; that does not mean the install is broken.
- **Security is not traded for numbers:** Defender, Memory Integrity and Secure Boot stay as Windows has them.
- **Toolbox graphics card overclocking is off** until you turn it on.
- **Laptops:** an earlier version was tested on two laptops, with no power or performance problems.

## How to check

Measure the same place in the same game for 1-2 minutes before and after, several times each. If the ranges of the runs overlap, the difference is not proven. The method: [Measure it yourself](kb:guides/measure-yourself).
