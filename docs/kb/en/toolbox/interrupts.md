---
id: interrupts
title: Interrupts
section: toolbox
area: cores
order: 8
summary: Which processor a device's interrupts are served on; you choose it by hand and it is written only when you press Write.
sources: [toolbox/app/src/shell_tools.cpp, toolbox/core/src/ffi/pages/hw.rs, toolbox/core/src/system/devices.rs, toolbox/core/src/system/boot_guard.rs, toolbox/README.md]
---
## What it does

Lists the PCI devices with their current pin ("Now any" or the processor). Interrupt placement is the user's decision: you choose a core for a device by hand, and Toolbox writes only when you press **Write**. Toolbox never places interrupts by itself, not at start, not after an update and not while a game runs.

- **Check 5 s**: measures for 5 seconds on which processors the device's driver did its interrupt work (for example "97% on 14"). It only measures and changes nothing.
- **Write**: for each device with a chosen core, saves the current values, writes the new policy, restarts the device and reads the values back; if they did not stick, the backup is put back.
- Storage controllers and devices without MSI are not shown and never changed.
- If the pin of the graphics card is gone (for example after a driver update), the tool only says so; you write it again or not.
- Refused while a game runs: the change restarts the device.

## What it writes

In `HKLM\SYSTEM\CurrentControlSet\Enum\<device>\Device Parameters\Interrupt Management\`:

- `Affinity Policy`: `AssignmentSetOverride` (binary mask of the chosen processor) and `DevicePolicy` = 4 (specified processors);
- `MessageSignaledInterruptProperties`: `MSISupported` and `MessageNumberLimit` are written with the device's current values.
- `DevicePriority` is never written; a `DevicePriority` that an older Toolbox version created where the device had none is deleted.

Also, in `%ProgramData%\Domain OS Toolbox`: `irq-backup.json` (the previous values of `AssignmentSetOverride`, `DevicePolicy`, `DevicePriority`, `MSISupported`, `MessageNumberLimit`) and `device-boot-guard.json`. The feature flag `devices-write` is set in `HKLM\SOFTWARE\Domain OS\Toolbox\Flags`. A restart of the graphics card resets an overclock to stock until it is applied again.

## How to put it back

- **Put all back** in this tool restores every device from the backup and restarts the devices; then restart Windows.
- Boot guard: if Windows goes down unexpectedly after a change, or a boot ends before Toolbox could confirm it, the next start of Toolbox reverts the changes by itself.
- `& "C:\Program Files\Domain OS\DomainScheduler.exe" --revert-devices` in an administrator PowerShell reverts them without the window, also from Safe Mode.
- Factory reset in Parameters reverts them too. [Put everything back](kb:toolbox/put-everything-back) does not touch device interrupts.

## When you do not need it

When you have not measured where a device's interrupt work lands and what it costs the game. The Windows default is fine for most systems; a pin to a busy game core can make things worse.
