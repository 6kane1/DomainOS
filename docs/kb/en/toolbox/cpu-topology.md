---
id: cpu-topology
title: CPU topology
section: toolbox
area: cores
order: 10
summary: Shows the cores, threads and processor of this PC; changes nothing.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/ffi/pages/mod.rs]
---
## What it does

Shows the processor name and the number of physical cores and logical threads, as Toolbox reads them from Windows. The core grids of [Game mask](kb:toolbox/game-mask), [Process affinity](kb:toolbox/process-affinity) and [Programs](kb:toolbox/programs) use the same topology.

## What it writes

Nothing.

## How to put it back

Nothing to put back.

## When you do not need it

When you already know your processor layout. It is a reference for the core tools.
