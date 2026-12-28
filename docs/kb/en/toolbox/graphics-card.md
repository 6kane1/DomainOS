---
id: graphics-card
title: Graphics card
section: toolbox
area: graphics
order: 18
summary: A careful overclock of the graphics card with named profiles, an NVIDIA undervolt mode and Reset to stock.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/ffi/pages/hw.rs, toolbox/core/src/gpu/profiles.rs, toolbox/core/src/gpu/undervolt.rs, toolbox/core/src/base/settings.rs, toolbox/README.md]
---
## What it does

Opens the graphics card window: card facts, live temperature, clock and power draw, sliders and profiles. Only **Apply**, the undervolt switch and **Reset to stock** write to the card; after Apply the values are read back.

- **NVIDIA** (through the NVIDIA driver): core and memory clock offsets and the voltage boost. **Undervolt mode**: the core offset with a graphics clock limit (or one flat point of the voltage curve) and the memory offset, a value counts as confirmed after 2 minutes without a driver reset; a driver reset or a crash takes it back to the last confirmed values or to stock.
- **AMD Radeon** (through the AMD driver's own interface): RX 5000 to 9000 maximum GPU and memory clock, power limit and, where offered, a voltage offset (lowering only); Polaris and Vega top-state clocks and power limit. Not yet run on real Radeon cards.
- Clocks are stored as offsets from the card's stock values and cut to the driver's range and to Toolbox's caps (+300 MHz core, +1500 MHz memory, never below -300 MHz; in the undervolt mode the core offset goes up to +500 MHz, held under the clock limit).
- **Apply at the start of Toolbox** re-applies a marked profile, but never after Windows went down unexpectedly since the last apply; values that crashed Windows are marked and ask for a confirmation.
- No fan control, no memory timings.

Do not expect more frames: on the author's RTX 5060 the undervolt gave about 10% less power and no more frames in CS2. Measure before and after.

## What it writes

- The clock values live in the graphics driver; they are lost when the card or Windows restarts, unless a profile is applied at start.
- `%ProgramData%\Domain OS Toolbox\gpu-profiles.json`: the profiles (names and offsets).
- `%ProgramData%\Domain OS Toolbox\gpu-undervolt.json`: the undervolt state (pending and confirmed values, the values before the mode).
- `HKLM\SOFTWARE\Domain OS\Toolbox`: `GpuOcAtStart`, `GpuOcCoreKHz`, `GpuOcMemKHz`, `GpuOcVoltPct`, `GpuOcAppliedUtc` for the apply at start and the crash guard.

## How to put it back

- **Reset to stock** writes the driver's own stock values; it also works after a failed apply or in a new session.
- Switching the undervolt mode off puts back the values from before the mode.
- [Put everything back](kb:toolbox/put-everything-back) and Factory reset put the undervolt back to stock.
- A restart of Windows drops a normal overclock unless "Apply at the start of Toolbox" is on.

## When you do not need it

When the card already runs at the clocks you want, or you do not plan to test stability yourself. An overclock can crash games and Windows; an undervolt lowers power and heat but does not add frames.
