---
id: dpc-latency
title: DPC latency and interrupts
section: guides
order: 30
summary: What DPCs and ISRs are, why driver work on the game's core can cause stutters and how to see it.
sources: [https://domainos.dev/guide-dpc-latency.html]
---
## What a DPC and an ISR are

When a device (graphics card, network card, USB) reports an event, the processor interrupts its current work and runs a short piece of driver code: the ISR, the interrupt service routine. Longer work is deferred to a DPC, a deferred procedure call that runs on the same core before any normal thread.

While a DPC or ISR runs on a core, a game thread on that core waits, even at the highest priority. Usually this takes microseconds. But if a driver works often and for long on the same core as the game's main thread, the delays add up and can show in the 1% and 0.1% low.

## How to see it

- The [Interrupts](kb:toolbox/interrupts) tool in Toolbox measures for 5 seconds on which processors a device's driver does its interrupt work.
- The DomainSchedTest report shows the game threads' waits: how often a thread waited for a core and for how long.
- Most interrupts and DPCs usually come from the graphics driver and the Windows graphics kernel, almost always on the same cores.

## What Toolbox does

Its main tool, [Game threads](kb:toolbox/game-threads), sets the priorities of the game's own threads. That does not help against a DPC or an ISR: they run before any thread. Against driver work on one core there is the [Game mask](kb:toolbox/game-mask), off by default: Windows prefers the chosen cores for the game, and you leave out the one that serves the device. It is a soft limit, and it goes back when the game closes.

The mask removes thread waits on that core. Whether the game gets smoother shows only in a measurement on your PC: the waits can go away while the frames stay the same.

We do not change random registry keys "to reduce latency" and we do not turn off Windows security. Every change in Domain OS is listed with its reason in the [reference of changes](kb:reference/index).

Interrupts themselves are never moved automatically: placing them is up to you, see [Interrupts by hand](kb:guides/interrupts-by-hand).

## What to measure with

DomainSchedTest, the project's benchmark tool, makes several runs in a row and one table with means and ranges. It is provided by the owner during tuning sessions; the rules are in [Measure it yourself](kb:guides/measure-yourself).
