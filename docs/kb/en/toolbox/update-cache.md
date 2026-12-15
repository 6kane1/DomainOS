---
id: update-cache
title: Update cache
section: toolbox
area: cleanup
order: 11
summary: Deletes Windows Update packages that are already installed.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/system/cleanup.rs, toolbox/README.md]
---
## What it does

Deletes files older than 7 days from `%SystemRoot%\SoftwareDistribution\Download`. While Windows waits for a restart to finish an update, these files are still needed: the tool then cleans nothing and says so in the journal.

- Only by the **Clean** button, and never while a game runs (nothing is counted or cleaned until it closes).
- Files a running program holds fail to delete and are skipped; nothing is forced or scheduled for a restart.
- Links and junctions are never followed. The listed folders themselves stay; only emptied sub-folders are removed.
- **Count again** recounts what can be freed.

## What it writes

Nothing is written. Files are deleted from `%SystemRoot%\SoftwareDistribution\Download`; a line with the freed size goes to the [Action journal](kb:toolbox/action-journal).

## How to put it back

Deleted files cannot be put back. Windows Update downloads a package again if it needs it.

## When you do not need it

When the disk has enough free space. The folder is managed by Windows Update and does not affect games.
