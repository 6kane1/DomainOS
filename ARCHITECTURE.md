# Architecture · Архитектура

How Domain OS is put together, for a second maintainer or a reviewer. The threat model is in
[THREATMODEL.md](THREATMODEL.md); the tests in [tests/README.md](tests/README.md).

```
            ┌───────────── GitHub (6kane1/DomainOS) ──────────────┐
 source ──► │ main: playbook/, toolbox/, tests/, tools/, workflows │──► Releases: DomainOS-Setup.exe + Toolbox .exe (attested)
            │ gh-pages: website + update/ (signed feeds)           │──► https://domainos.dev/
            └──────────────────────────────────────────────────────┘
                         │ Domain OS Setup installs the playbook        ▲ Setup and Toolbox read the signed feeds
                         ▼                                              │
   Windows PC ── playbook scripts (as TrustedInstaller/admin) ── %ProgramData%\Domain OS (state for Undo)
             └── Domain OS Toolbox (admin, tray) ── %ProgramData%\Domain OS Toolbox (settings, backups)
```

## 1. Playbook (`playbook/`)
The playbook is carried by Domain OS Setup and run by `Run-Setup.ps1` (see [setup/README.md](setup/README.md)): `playbook.conf` (options, supported builds) and `Configuration/Tasks/*.yml` (every registry
value, service, scheduled task and app the playbook changes). Scripts in `Executables/`:

| Script | Role |
|---|---|
| `Test-Edition.ps1` | first step: stops on anything but Windows 11 Pro 25H2/26H2, before any change |
| `Save-State.ps1` | before the first change: the original value of everything the task files touch → `%ProgramData%\Domain OS\Undo\state.json` + a never-changed copy `state.original.json` (written via `.tmp`, read back, then swapped) |
| `Install-DomainOS.ps1 -Part …` | the playbook's own steps (Toolbox, Start menu entries, the right-click menu script, `undo-allowlist.txt` in Program Files) |
| `Undo-DomainOS.ps1` | puts every saved item back; only items on the allow-list; items only SYSTEM / TrustedInstaller may change go to `Undo-AsSystem.ps1` (one-shot SYSTEM task, removed right after) |
| `Check-DomainOS.ps1` | read-only report: every expected change (`expected.json`, generated from the task files by `tools/gen-expected.py`), Undo readiness incl. a `-WhatIf` dry run, Windows health |
| `DomainOS-Common.ps1` | shared code: file trust (`Test-DomainOSFile`: owner SYSTEM/Administrators/TrustedInstaller, not a link), the allow-list, the strict `.reg` import (`Import-DomainOSRegFile`), the account the playbook runs for |

Rules every script keeps: Windows PowerShell 5.1 syntax; stop on any error; nothing is read from a place a standard
user can change without an owner check; every change has an Undo entry.

`setup/build.sh` packs the playbook into `DomainOS-Setup.exe` and into the package `domainos-<version>.pkg`, the same
payload for the update lists. The root `build.sh` makes the older AME Wizard archive (`.apbx`); it is no longer released.

## 2. Toolbox (`toolbox/`, native since 1.17.0: Rust + C++20 / Dear ImGui / DirectX 11)
`core/` is the Rust crate `dos_core` (all the logic, tested on Linux with a fake Windows, built as a static library),
`threadmap/` the Rust crate of the thread map (linked into `dos_core`; its page is not in the window), `app/` the C++20 window, tray and pages on
Dear ImGui + DirectX 11 + Win32, which only draws and calls the core through its C ABI (`core/src/ffi`,
`app/src/dos_core.h`). `toolbox/build.sh` cross-builds one static `DomainScheduler.exe` (about 7 MB) on Linux. The exe
name, install folder, scheduled task, registry settings, state folder, command-line switches and update keys are those
of the C# / .NET 8 / WPF Toolbox up to 1.16.x, which it replaces.

| Part (`toolbox/core/src/…`) | What it does |
|---|---|
| `auto/controller`, `auto/games`, `engine/engine` | Game threads (2.0.0): takes a game of the list by its process name, sets the priorities of its threads by the rules of its profile (thread name or module; the first rule that fits wins), looks again every 2 seconds for the first two minutes and every 10 seconds after that, and puts everything back when the game closes. The two core tools (game mask by processor sets, process affinity) are off by default |
| `engine/programs` | Programs: own cores for single programs while a game runs. `engine/strict_sys` and `engine/sys_layer` belong to the System threads tool, which was removed: Toolbox no longer lowers Windows or background programs |
| `engine/guard` | never opens a game under a kernel anti-cheat, anti-cheat processes or system-critical processes |
| `etw/irq`, `etw/frames` | private ETW sessions: live DPC/ISR per processor (interrupt-busy cores), DXGI Present events (frame times) |
| `topo/irq_layout`, `etw/irq_auto`, `system/devices` | Interrupts: which core serves a device (written only by a button, with a backup and a put back; the boot guard undoes it when Windows does not start), and the 5 second check that only measures |
| `gpu/profiles`, `gpu/nv_oc`, `gpu/amd_oc`, `system/boot_guard` | GPU overclock profiles (offsets only, driver-reported limits, AMD voltage only lowered); the boot guard detects an unexpected shutdown after an apply; crashed values are remembered (1.16.0) |
| `system/updater` (incl. `TesterKey`), `ffi/update_service` | signed update feeds, SHA-256-checked downloads, sealed test builds, `.prev` copy for rollback |
| `base/state_dir`, `base/settings`, `system/store` | the protected data folder `%ProgramData%\Domain OS Toolbox` (owner and ACL checked, repaired), settings in HKLM |
| `etw/check_trace`, `auto/check_stats`, `etw/thread_map`, `threadmap/` | measuring code of the earlier Check and Thread map pages; neither page is in the window |
| `app/src/light.h`, `app/src/spectrum.h` | the moving background of the window, drawn by the graphics card in two passes at a third of the window size, and the colour lines that use its clock; it stands still during a game, without focus, on battery, with the animation effects of Windows off or with Parameters > Moving background off |

## 3. Updates
- `gh-pages/update/stable-native.json` + `.sig`: the feed of the native Toolbox (1.17.0+). ECDSA P-256 over SHA-256,
  main key on the author's PC, backup key offline. Toolbox accepts a feed signed by any key it knows; every file in the
  feed is checked by size and SHA-256.
- `update/test-native.bin` + `.sig`: its test feed, AES-256-GCM-sealed with the tester key, then signed. Test builds
  are sealed the same way (`tools/publish-test-build.py`).
- Both lists can also carry `"domainos"` (the newest Domain OS package: `version`, `url`, `sha256`, `size`, notes) and
  `"setup"` (the newest Setup by `setup_version`). Domain OS Setup reads them with the same keys and checks.
- `update/stable.json` and `update/test.bin`: the feeds the C# Toolbox 1.16.x reads, signed with the same keys. The C#
  Toolbox is not moved to the native one through the feed; the native one comes with Domain OS.
- After an update the previous exe stays as `.prev`; if the new one does not start, it comes back by itself.

## 4. Build, test, release
| Workflow | What |
|---|---|
| `tests.yml` | on every push/PR: Ubuntu `run-all.py` (playbook, Pester, guides, Toolbox `cargo test`, bot, website + signed feeds, workflows), Windows PowerShell 5.1 + Toolbox `cargo test` on Windows, a real apply → check → undo on a Windows Server runner (default and all options) |
| `toolbox-build.yml` | cross-builds the Toolbox exe on ubuntu-latest with the pinned toolchain (`.github/actions/native-toolchain`, llvm-mingw checked by SHA-256, `cargo --locked`, `--remap-path-prefix`), attests it (Sigstore) and an SPDX SBOM (`tools/make-sbom-native.py`) |
| `setup.yml` | on every pull request that touches Setup or the playbook: builds Setup, a real install → update → undo on Windows, and a click through every function of the window in English and Russian; not a release |
| `setup-release.yml` | downloads the attested Toolbox exe, verifies it, builds and attests `DomainOS-Setup.exe` and `domainos-<version>.pkg`, attaches them with `SHA256SUMS.txt` to a draft release |
| `apbx-build.yml` | the former release path (AME Wizard archive), by hand only |
| `pages.yml`, `discord-bot.yml` | website deploy, the Discord bot |

`main` is protected: changes only through a pull request with the four test jobs green, no force-push, also for
administrators. Actions are pinned by commit SHA. Stable releases go out only after test builds soaked with testers.

## 5. Measuring tools
DomainSchedTest (ETW ready-thread waits + frames, `--runs`, `--etl`) is not in this repository and has no public
download; `tools/DomainOS-Report.ps1` packs its result into one zip for a test report. Both only read.

---
Русский кратко: плейбук ставит Domain OS Setup; он сохраняет исходное состояние до первого изменения и всё возвращает через Undo по
разрешённому списку; Toolbox (с 1.17.0 нативный: ядро на Rust, окно на C++ / Dear ImGui) задаёт приоритеты потоков самой игры по правилам её профиля и возвращает их, когда игра закрывается; обновления — только
подписанные фиды с проверкой SHA-256; сборки — на GitHub с аттестацией; `main` защищён (только PR с зелёными тестами).
