---
id: programs
title: Programs
section: toolbox
area: cores
order: 7
summary: Own cores for single programs of your list, only while a game runs.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/engine/programs.rs, toolbox/core/src/base/settings.rs, toolbox/README.md]
---
## What it does

You add a program by its file name (for example `discord.exe`) and pick its cores in the grid. While a game runs, that program gets a hard affinity to those cores. Only the affinity is set; class, disk and memory priority are not touched. Off by default (the list is empty).

- Windows passes the affinity on to child processes. A child that is itself on the list keeps the list's cores during the game and afterwards gets the parent's original affinity; any other child gets its normal cores back at once.
- Windows system processes and the games of the list are refused when you add them. Security and anti-cheat processes, games under an anti-cheat, the running game and Toolbox itself are never changed, even when listed.

## What it writes

- `HKCU\Software\DomainScheduler\Affinity`: one value per program, name = file name, data = hex core mask.
- The affinity of the running program: in memory only, while a game runs.

## How to put it back

- Delete the program from the list: its cores go back at once.
- When the game closes, the programs get their cores back. [Put everything back](kb:toolbox/put-everything-back) also returns them.

## When you do not need it

When no background program competes with the game for CPU time in a measurement. Moving a program onto few cores can make that program itself slower.
