---
id: nvidia-driver
title: NVIDIA driver
section: toolbox
area: graphics
order: 18
summary: Reads and writes the 3D settings of the NVIDIA driver by sections, with a backup of every original value.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/gpu/nv_drs.rs, toolbox/core/src/ffi/pages/nvd.rs, toolbox/README.md]
---
## What it does

Opens a window with the driver's 3D settings (NVAPI driver settings):

- **Profiles**: the base profile (all games) or the profile of a game from the Toolbox game list. A missing program profile is created on the first write as "Domain OS game.exe".
- **117 settings in 10 sections** (frames and latency, G-SYNC, antialiasing, textures, DLSS, frame generation, image, power/memory/shaders, compatibility, indicators), each with a short description and a level (basic, advanced, service). Settings of the profile outside the catalog are listed as they are.
- Nothing is written until **Apply**, which lists every change first. Every write is read back; a value the driver did not keep is put back.
- **Import .nip** shows a preview of every change before writing; **Export .nip** writes the profile to Downloads.
- Only driver settings: no game process is opened, so it is the same for games under an anti-cheat.

## What it writes

- The settings in the NVIDIA driver's settings store (base or program profile); a new program profile when one is missing.
- `%ProgramData%\Domain OS Toolbox\nvidia-backup.json`: before the first change of a setting, its original state (absent, NVIDIA's value or a user value).
- Export: a `.nip` file in Downloads.

## How to put it back

- **Restore backup** returns every setting Toolbox changed to its original state.
- Factory reset in Parameters does the same. [Put everything back](kb:toolbox/put-everything-back) does not touch driver settings.

## When you do not need it

When the driver defaults suit you, or you have no NVIDIA card. Change one setting at a time and measure; driver settings are not a source of free frames. Run so far on the author's RTX 5060; other cards and drivers are not checked yet.
