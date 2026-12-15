---
id: cs2-death-respawn-hitches
title: Visible CS2 hitches in deathmatch
section: research
order: 20
summary: Where the visible hitches in CS2 deathmatch come from and whether Windows, the driver or the hardware can remove them.
sources: ["author's measurement notes (not published)", https://6kane1.github.io/DomainOS/guide-cs2-death-stutter.html]
---
## Question

In deathmatch CS2 shows rare long frames that you can see on a 240 Hz monitor (longer than one refresh, 4.17 ms). Are they caused by Windows, the driver, the hardware or the game?

## Method

- PC: Ryzen 7 7800X3D, RTX 5060, Windows 11 26H2, Domain OS, CS2 deathmatch.
- 03.12.2026: an empty map without bots, 30 seconds with and without the `kill` console command every 5 seconds.
- 11 to 14.12.2026: 27 SchedTest runs (494 s in total), then all 87 unique CS2 runs. Long frames were checked for partners at fixed distances.
- 14.12.2026: one 60 s PresentMon 2.6.0 recording (2x MSAA, 738 FPS) to compare the time between presents (what SchedTest measures) with the time between display changes (what the screen shows). After the recording the player was asked how many times he died.

## Numbers

| Check | Result |
|---|---|
| Empty map, no kills, 30 s | no hitch, longest frame 2.0 ms |
| Empty map, `kill` every 5 s | 8 hitches as 4 pairs 1.0 s apart: 4.0 to 4.9 ms at death, 6.7 to 7.1 ms at respawn |
| 27 DM runs, frames over 4.2 ms | 43 pairs 0.54 to 0.61 s apart (about 6 expected by chance), about 6.6 + 7.3 ms, one pair per 11 s |
| 27 DM runs, mean worst 0.1% | 222 FPS, 308 FPS with the pairs removed |
| 27 DM runs, mean worst 1% | 395 FPS, 427 FPS with the pairs removed |
| 87 runs | about 80% of visible long frames sit in pairs 0.5 to 0.7 s apart |
| PresentMon, 60 s | 8 frames over 4.17 ms by present, 7 of them also on the display, none on the display only |
| PresentMon, the 7 visible frames | three pairs 0.59 to 0.61 s apart, none reaches two refreshes; CPU busy 4.1 to 6.5 ms while the GPU waited 2 to 6 ms |
| Player's deaths in that recording | exactly 3 |
| 1% low, present vs display | 473 vs 528 FPS |
| 0.1% low, present vs display | 353 vs 418 FPS |

## Verdict

- Visible hitches in CS2 deathmatch on this PC are the player's own death and respawn: three deaths gave three hitch pairs.
- They are on the CPU side of the game (CPU busy while the GPU waits), so GPU settings and GPU overclocking cannot remove them, and nothing in Windows, the driver or the hardware needs fixing for them.
- The number of deaths in a short run moves the 0.1% low a lot. When comparing settings in deathmatch, count deaths or remove the death and respawn pairs before comparing, or use a scene without deaths.
- Lows computed from presents are more pessimistic than what the display shows (1% low 473 vs 528 FPS in the same recording).

## Limits

- One PC. The respawn delay in deathmatch was not measured on its own; the link to death is proven on the empty map and by the death count in one recording.
- Ordinary frames in the PresentMon recording were GPU-bound (GPU busy 1.34 ms of 1.33 ms per frame); on a CPU-bound PC the picture can differ.
- The death panel of the CS2 interface has a world blur, a 0.3 s fade and a camera flash animation. Whether they cause the work was not tested.
- See also [Panorama UI work in CS2 long frames](kb:research/cs2-panorama-hitches) and the guide [Why CS2 stutters](kb:guides/cs2-death-stutter).
