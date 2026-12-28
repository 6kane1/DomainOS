---
id: "toolbox-2-2-0"
title: "Toolbox 2.2.0 (28.12.2026)"
section: "versions"
area: "toolbox"
order: 240
summary: "New look, the one of domainos.dev: the list of tools at the left, the open tool at the right, the sections as tabs in the header."
sources: ["CHANGELOG.md"]
generated: true
---

- **New look, the one of domainos.dev:** the list of tools at the left, the open tool at the right, the sections as tabs in the header. The start page shows the state in one large word with "Turn on" and "Undo everything". No tool or setting was removed.
- **The graphics card draws the window**, before it was the processor (still used when there is no graphics driver). Measured by the author on a 7800X3D and an RTX 5060 at 60 frames a second: 36 ms of one thread per second and 0.6 % of the card. Memory with the window open: about 70 MB, before 20.
- **The moving background** stands still while a game runs, when another window is in front, on battery, when animation effects are off in Windows, and with Parameters > Moving background off. With the window in the tray nothing is drawn.
- **Tray panel** in the same look, its text drawn like in the window. A wide drop-down list no longer leaves the window.
