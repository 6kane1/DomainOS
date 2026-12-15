---
id: program-caches
title: Program caches
section: toolbox
area: cleanup
order: 14
summary: Deletes the caches of Discord, Steam and the Chrome and Edge browsers.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/system/cleanup.rs, toolbox/README.md]
---
## What it does

Deletes files from the cache folders of Discord (`%APPDATA%\discord\Cache`, `Code Cache`, `GPUCache`), Steam (`%LOCALAPPDATA%\Steam\htmlcache`) and the default profile of Chrome and Edge (`User Data\Default\Cache` and `Code Cache`). There is no age limit; files the running program holds are skipped. Logins, settings and history are not in these folders.

- Only by the **Clean** button, and never while a game runs (nothing is counted or cleaned until it closes).
- Files a running program holds fail to delete and are skipped; nothing is forced or scheduled for a restart.
- Links and junctions are never followed. The listed folders themselves stay; only emptied sub-folders are removed.
- **Count again** recounts what can be freed.

## What it writes

Nothing is written. Files are deleted from the folders above; the result goes to the [Action journal](kb:toolbox/action-journal).

## How to put it back

Deleted cache files cannot be put back. The programs build their caches again, so their first start after cleaning can be slower.

## When you do not need it

When the disk has enough free space. A cache makes its program faster; deleting it gives nothing to games.
