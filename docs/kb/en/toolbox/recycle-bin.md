---
id: recycle-bin
title: Recycle bin
section: toolbox
area: cleanup
order: 16
summary: Empties the Recycle Bin of every drive.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/system/cleanup.rs, toolbox/README.md]
---
## What it does

Empties the Recycle Bin on every drive with the Windows call for it. The button names the size and asks for a confirmation ("Delete ... for good"); a double click does not confirm.

- Only by the button, and never while a game runs.
- **Count again** recounts the size.

## What it writes

Nothing is written. The Recycle Bin is emptied; the result goes to the [Action journal](kb:toolbox/action-journal).

## How to put it back

Not possible: what is deleted from the Recycle Bin is gone for good.

## When you do not need it

When the Recycle Bin still holds something you may want back.
