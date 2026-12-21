---
id: error-reports
title: Error reports
section: toolbox
area: cleanup
order: 13
summary: Deletes Windows error reports and crash dumps older than 7 days.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/system/cleanup.rs, toolbox/README.md]
---
## What it does

Deletes files older than 7 days from the Windows Error Reporting folders `ReportArchive` and `ReportQueue` (under `%ProgramData%\Microsoft\Windows\WER` and `%LOCALAPPDATA%\Microsoft\Windows\WER`) and from `%LOCALAPPDATA%\CrashDumps`.

- Only by the **Clean** button, and never while a game runs (nothing is counted or cleaned until it closes).
- Files a running program holds fail to delete and are skipped; nothing is forced or scheduled for a restart.
- Links and junctions are never followed. The listed folders themselves stay; only emptied sub-folders are removed.
- **Count again** recounts what can be freed.

## What it writes

Nothing is written. Files are deleted from the folders above; the result goes to the [Action journal](kb:toolbox/action-journal).

## How to put it back

Deleted reports and dumps cannot be put back. Reports of the last 7 days stay.

## When you do not need it

When you are investigating a crash: keep the dumps until you are done. Otherwise these files only take disk space.
