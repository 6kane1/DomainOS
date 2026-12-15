---
id: interrupts-by-hand
title: Interrupts by hand
section: guides
order: 70
summary: How to choose a core for a device's interrupts yourself with the Toolbox Interrupts tool, check the result and undo it.
sources: [toolbox/README.md, "research notes MYSH-ot-USB-do-igry-2026-12-13.txt (not published)", "research notes ITOG-chto-dobavit-i-testirovat.md (not published)", "author's measurement notes (not published)", https://6kane1.github.io/DomainOS/guide-cs2-death-stutter.html]
---
## The rule

Interrupt affinity is placed by the user, by hand, only. Neither the Domain OS playbook nor Toolbox pins interrupts automatically, also not after an update from an older Toolbox. A device's interrupts move only when you press the button for that device.

## The tool

Toolbox, section Cores, tool **Interrupts**:

- It shows which core each device is served on.
- A 5-second check only measures; it changes nothing.
- Writing a core first saves the current values, then writes the device's interrupt affinity policy and restarts the device.
- **Put all back** restores the saved values.
- Nothing is written or put back while a game runs.

Toolbox writes the pin itself (`DevicePolicy` and `AssignmentSetOverride` under the device's `Interrupt Management\Affinity Policy` key). It does not write `DevicePriority`: acpi.sys overwrites that value before the interrupt vectors are chosen, so it has no effect.

## How to choose a core

1. Measure first. Record a few runs as described in [Measure it yourself](kb:guides/measure-yourself). The DomainSchedTest report lists the game's busiest threads and the cores they ran on; note where the main thread and the render thread run.
2. Keep the graphics card and the mouse's USB controller off the cores the game's main and render threads use. While a DPC or ISR runs on a core, a game thread there waits, whatever its priority.
3. Avoid CPU 0 for the game's main thread and be careful with it for devices: Windows does much of its own work there.
4. Pick one logical CPU for the busy device and keep the game off exactly that one with the Toolbox game mask. Do not remove more CPUs than needed: CS2 has more than 15 threads of equal priority, and with fewer cores they wait for each other.
5. Measure again with the same number of runs and the same scene, and compare means and ranges.

What was measured on one PC (Ryzen 7 7800X3D, RTX 5060, CS2):

| Layout | Result |
|---|---|
| GPU interrupts on CPU 14, no game mask | 730 to 915 game waits over 0.1 ms per 90 s |
| GPU interrupts on CPU 14, mask without 14 | 4 waits over 0.1 ms per 150 s |
| GPU interrupts on CPU 4 and 6 (cores the game uses), no mask | game waits over 20 us rose from 5 to 6 to 159 per second |
| Mouse controller on CPU 0 | mouse path p99 53 us |
| Mouse controller on CPU 14 with the GPU | mouse path p99 107 us (one recording) |

Frames did not change beyond the noise in any of these layouts; the waits did. Details: [Interrupt layouts and the game mask in CS2](kb:research/cs2-interrupt-layout) and [The mouse path from USB to CS2](kb:research/mouse-path-dwm).

## After a driver update

A graphics driver update can make Windows recreate the device, and its pin is then gone. Toolbox names a lost pin of the graphics card. Open Interrupts after every driver update and set the core again if you want it.

## How to undo

- In the Interrupts tool: **Put all back**, outside a game.
- **Restore all devices** and Toolbox Undo also put the saved device values back. One failing device does not stop the rest.
- If you never pressed a write button, nothing was changed.
