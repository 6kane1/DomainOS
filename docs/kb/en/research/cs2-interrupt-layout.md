---
id: cs2-interrupt-layout
title: Interrupt layouts and the game mask in CS2
section: research
order: 50
summary: What happens to CS2 thread waits and frames when the GPU interrupts move onto cores the game uses, with and without a game mask.
sources: ["author's measurement notes (not published)", "research notes PLANIROVSHCHIK-status-2026-12-12.txt (not published)", https://6kane1.github.io/DomainOS/guide-cs2-death-stutter.html]
---
## Question

Where should the GPU, USB, audio and network interrupts sit, and does the layout change thread waits or frames in CS2?

## Method

- 13.12.2026. PC: Ryzen 7 7800X3D (16 logical CPUs, one L3), RTX 5060, Windows 11 26H2, CS2 deathmatch.
- Starting layout: GPU and USB controller interrupts on CPU 14, Toolbox game mask with every CPU except 14, audio and network not pinned.
- Alternative layout: GPU interrupts on CPU 4 and 6, USB on 10, PCI audio on 2, network on 12. Measured without a mask and with a mask without CPU 4 and 6.
- 3 runs per variant with SchedTest. Frames are given as average FPS / 1% low / 0.1% low.
- All interrupt changes were made by hand by the PC owner.

## Numbers

| Layout | cs2 waits over 20 us per second | of them MainThrd | cs2 wait p99.9, us | Frames |
|---|---|---|---|---|
| GPU + USB on 14, mask without 14 (morning) | 5 to 6 | 0.8 | 5 | 777 / 498 / 350 |
| GPU on 4 + 6, USB 10, no mask | 159 | 27 | 39 | 770 / 499 / 339 |
| GPU on 4 + 6, USB 10, mask without 4 and 6 | 19 | 1.5 | 7.9 | 759 / 462 / 314 |
| GPU + USB on 14, mask without 14, 2x MSAA (evening) | not given | 0.6 | 4.7 | 728 / 441 / 281 |
| GPU + USB on 14, mask without 14, no MSAA (evening) | not given (1 to 3 waits over 50 us per run) | not given | 4.3 to 4.5 | 825 / 523 / 350 |

In the no-mask alternative layout the GPU interrupts split about evenly over CPU 4 (8.7%) and CPU 6 (7.5%), and 85% of the game's waits were on those two CPUs behind nvlddmkm and dxgkrnl.

An earlier series (03.12) with GPU interrupts on CPU 14: no mask 730 to 915 waits over 0.1 ms per 90 s, mask without 14 only 4 per 150 s; masks that removed more CPUs were worse. Details in the guide [Why CS2 stutters](kb:guides/cs2-death-stutter). A mask without CPU 0 (11.12) gave 5 to 10 times more queuing between the game's own threads.

## Verdict

- Putting the GPU interrupts on cores the game uses raised the game's waits about 30 times. A mask that keeps the game off those cores brings most of it back.
- The best waits came from one interrupt core for GPU and USB and a mask without exactly that logical CPU. Removing more CPUs from the mask makes the game's 15+ equal-priority threads wait for each other.
- Frames did not follow the waits. The evening drop to 728 / 441 / 281 was 2x MSAA plus match noise: the same layout without MSAA gave 825 / 523 / 350, equal to the day before within the spread.
- The layout on this PC stays: GPU and USB on CPU 14, game mask without 14.

## Limits

- One PC with one L3. Recordings with WPR and live SchedTest were mixed in one comparison, and there was no same-day baseline for the no-mask run, so the frame numbers are not a clean comparison; the wait numbers are.
- A third layout (GPU on 14, USB 10, audio 2, network 12) was judged worse by the PC owner, but its files were not analysed.
- Interrupt placement is done by the user only, see [Interrupts by hand](kb:guides/interrupts-by-hand).
