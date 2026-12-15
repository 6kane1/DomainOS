---
id: temporary-files
title: Temporary files
section: toolbox
area: cleanup
order: 12
summary: Deletes temporary files of the user and of Windows older than one day.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/system/cleanup.rs, toolbox/README.md]
---
## What it does

Deletes files older than 1 day from `%TEMP%` and `%SystemRoot%\Temp`. The age of a file is the later of its creation and change time, so a program that just unpacked itself keeps its files. `%TEMP%` is cleaned only when it is a real folder for temporary files: a drive root or a system folder is refused.

- Only by the **Clean** button, and never while a game runs (nothing is counted or cleaned until it closes).
- Files a running program holds fail to delete and are skipped; nothing is forced or scheduled for a restart.
- Links and junctions are never followed. The listed folders themselves stay; only emptied sub-folders are removed.
- **Count again** recounts what can be freed.

## What it writes

Nothing is written. Files are deleted from `%TEMP%` and `%SystemRoot%\Temp`; the result goes to the [Action journal](kb:toolbox/action-journal).

## How to put it back

Deleted files cannot be put back. Programs create new temporary files as they need them.

## When you do not need it

When the disk has enough free space. Temporary files do not affect game performance.
