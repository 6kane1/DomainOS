# extras/ - files used by hand

| File | When | What |
|---|---|---|
| `No-WU-Drivers.reg` | on a clean Windows, **before the first connection to the internet** | Windows Update stops delivering drivers (`ExcludeWUDriversInQualityUpdate` = 1, `SearchOrderConfig` = 0) |

Why before the install: otherwise Windows Update installs its own drivers in the first minutes online, before
Domain OS can forbid it. Domain OS sets the same two values (option "No drivers from Windows Update"). Because this
file runs before Domain OS saves its state, Undo treats the values as your own and keeps them; to give them back,
set `ExcludeWUDriversInQualityUpdate` to 0 (or delete it) and `SearchOrderConfig` to 1.

Run: double-click the file and confirm, or `reg import No-WU-Drivers.reg` in an administrator terminal.
Which drivers to install instead: after the install, Domain OS Setup, Check section, the **Drivers guide** button.
