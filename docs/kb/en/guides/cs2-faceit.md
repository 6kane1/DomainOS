---
id: cs2-faceit
title: CS2 under FACEIT AC
section: guides
order: 90
summary: What Toolbox can and cannot do for CS2 while FACEIT AC runs, and what Memory Integrity costs. State of 15 December 2026.
sources: [README.md]
---
## What FACEIT allows

FACEIT confirmed in writing on 25 November 2026 that Toolbox may set the priority class, thread priority, ideal processor, affinity and IFEO class of cs2.exe. Toolbox uses only documented Windows calls. It never opens, reads or changes FACEIT processes, files or drivers, and never works around the anti-cheat.

## Works

- **Game detection:** cs2.exe is recognised by name and window, although FACEIT blocks reading its memory.
- **Game mask** (CPU Sets on the process).
- **Core reserve, interrupts, power plan, cleanup, NVIDIA driver and graphics card tools:** they do not touch the game process.
- **Priority class at start** (Image File Execution Options): in test builds of Toolbox. Start FACEIT first, then CS2.
- **Measurements:** WPR traces read Windows events and work during a match.

## Does not work

- **Thread rules** (priority by thread name or module) and the **preferred core** in them: FACEIT AC refuses the access. Toolbox reads every value back and writes to the journal, for example, `Windows refused the priority of 8 of 9 threads`.
- Without FACEIT running, all thread rules work as usual.

## What Memory Integrity costs

FACEIT needs Memory Integrity (HVCI), which runs on the Windows hypervisor. One PC, CS2 deathmatch, 3 runs each, virtualisation on with FACEIT AC against neither: average FPS -7%, 1% low -9%, waits of the game's threads for a core about twice as long (p99 from 3.1 to 6.5 us). Thread rules were also off in the FACEIT runs, so the share of each cause is not separated.
