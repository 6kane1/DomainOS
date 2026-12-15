---
id: cs2-panorama-hitches
title: Panorama UI work in CS2 long frames
section: research
order: 40
summary: What the CS2 main thread is doing during long frames, and whether drivers or thread waits explain them.
sources: ["author's measurement notes (not published)", https://6kane1.github.io/DomainOS/guide-cs2-death-stutter.html]
---
## Question

When CS2 shows a long frame, is the main thread waiting for a core (a Windows or driver problem) or is it busy with its own work?

## Method

- 04.12.2026. PC: Ryzen 7 7800X3D, RTX 5060, CS2 without a frame cap (about 740 FPS).
- WPR recordings with the profiles `DomainOS-Scheduler-Frames.wprp` (context switches, ready threads, DPCs, interrupts, frames) and `DomainOS-Anatomy.wprp` (the same plus CPU samples, so the modules a thread runs in are visible).
- For every long frame: how long the main thread ran, which modules the samples fell into, and which DPCs ran on which cores.

## Numbers

| Measure | Value |
|---|---|
| Longest wait, MainThrd | 62 and 64 us |
| Longest wait, GlobPool workers | 52 to 69 us |
| Longest wait, render thread | under 50 us |
| Waits over 100 us | only SaveJob/0 and NVIDIA driver threads |
| GPU DPC/ISR (dxgkrnl, nvlddmkm) | all on CPU 14, about 17% of it, longest about 250 us |
| DPC/ISR share on the game's CPUs | 0.01% |
| Long frames with the main thread busy the whole frame | 41 of 42 |
| Samples in panorama.dll, long frames / normal frames | 24% / 7% |
| Modules seen only in the spikes | v8.dll, pango and glib |
| Period of the spikes | 0.59 to 0.62 s |
| Visible hitches | about 1 per 5 s |

## Verdict

- Long frames are game work, not waiting: the main thread runs for the whole frame, mostly in the Panorama interface code (panorama.dll, its JavaScript engine v8.dll and the text layout libraries).
- GPU driver DPCs sat on one core that the game barely used, and no third-party driver showed up.
- Playbook test build 2.4.6 of that week (maintenance, four autologgers and device power saving switched off) gave no measurable change in these numbers.
- Later the 0.6 s pairs were tied to own death and respawn in deathmatch (see [Visible CS2 hitches in deathmatch](kb:research/cs2-death-respawn-hitches)). The death and respawn screens are drawn by Panorama, so the two findings fit together; that link is an inference, not measured.

## Limits

- One PC, recordings of one day.
- A "70 us" longest wait seen the day before came from capped or empty-map runs; an uncapped run that day had a 484 us maximum. Waits depend on the scene and on the frame cap.
