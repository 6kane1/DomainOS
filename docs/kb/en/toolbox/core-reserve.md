---
id: core-reserve
title: Core reserve
section: toolbox
area: cores
order: 9
summary: Windows keeps ordinary programs off the reserved cores; only the non-game cores of a processor with a checked split, after a restart.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/ffi/pages/opt.rs, toolbox/core/src/topo/reservation.rs, toolbox/README.md]
---
## What it does

Reserves the cores outside the game half of a split processor, so Windows keeps ordinary threads off them after the next restart. Only processors with a checked split (two-die X3D, Intel hybrid) are offered, and exactly their non-game cores; nothing else can be chosen.

Checks shown before writing: the processor splits into game and other cores, processor 0 is not in the reserve, only whole cores are reserved, the value is read back and the write is cancelled if it differs. Refused while a game runs.

While the reserve is on, devices without a pin of their own move their interrupts onto the game cores.

## What it writes

- `HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Kernel`, value `ReservedCpuSets` (binary mask). Takes effect after a restart of Windows.
- `%ProgramData%\Domain OS Toolbox\reserved-cpusets.bak`: the previous value (or "absent"), saved before the first write.

## How to put it back

- **Remove the reserve** writes the saved value back (or deletes the value); then restart Windows.
- Factory reset in Parameters does the same. [Put everything back](kb:toolbox/put-everything-back) does not touch it.

## When you do not need it

On a single-die processor without a split (the tool is not offered there), or when you have not measured that background work on the game cores costs you frame time. The reserve also moves unpinned interrupts onto the game cores, which can cost more than it gives.
