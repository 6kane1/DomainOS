---
id: shader-caches
title: Shader caches
section: toolbox
area: cleanup
order: 15
summary: Deletes the shader caches of the graphics driver and of DirectX; games build them again at their first start.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/system/cleanup.rs, toolbox/README.md]
---
## What it does

Deletes files from the NVIDIA caches (`DXCache` and `GLCache` under `%LOCALAPPDATA%\NVIDIA` and `LocalLow\NVIDIA\PerDriverVersion`), the AMD caches (`%LOCALAPPDATA%\AMD\DxCache`, `DxcCache`) and the DirectX cache (`%LOCALAPPDATA%\D3DSCache`). There is no age limit. Games compile their shaders again: the first match or level after cleaning can stutter.

- Only by the **Clean** button, and never while a game runs (nothing is counted or cleaned until it closes).
- Files a running program holds fail to delete and are skipped; nothing is forced or scheduled for a restart.
- Links and junctions are never followed. The listed folders themselves stay; only emptied sub-folders are removed.
- **Count again** recounts what can be freed.

## What it writes

Nothing is written. Files are deleted from the folders above; the journal notes that games will compile shaders again.

## How to put it back

Deleted shaders cannot be put back; the driver and the games build them again while you play.

## When you do not need it

In normal use. It makes sense after a driver change if a game shows shader-related problems, or to free space. It does not make games faster.
