---
id: action-journal
title: Action journal
section: toolbox
area: journal
order: 22
summary: What the program did, line by line, newest first.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/ffi/pages/opt.rs, toolbox/core/src/base/app_log.rs]
---
## What it does

Shows the last 80 lines of the Toolbox log, newest first, refreshed every second. Warnings and errors are marked. **Open the log folder** opens the folder with the full log file.

## What it writes

Nothing by itself. The program writes its log to `%ProgramData%\Domain OS Toolbox\log.txt`.

## How to put it back

Nothing to put back.

## When you do not need it

When everything works. Read it when a game is not handled, a change was refused, or you report a problem.
