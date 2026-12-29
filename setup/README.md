# setup/ - Domain OS Setup

Domain OS Setup is the one way to install, check, update and undo Domain OS. One exe, `DomainOS-Setup.exe` (the file
name carries no number), with the playbook inside. Setup has its own version, `setup/VERSION` (the final
program, updated rarely); the Domain OS version inside is `<Version>` in `playbook/playbook.conf`. The window shows
`Domain OS <version> (<channel>)` in the title bar of every page and Setup's version in the bottom line. User-facing description:
the [reference](../docs/REFERENCE.md#domain-os-setup).

The window has four sections:

- **Setup** (**Options** on a PC with Domain OS): the PC check (Windows 11 Pro 25H2 / 26H2, administrator, no restart pending, disk space, internet, power,
  an earlier Domain OS), the options of `playbook.conf` with Setup's own titles and descriptions, **Install** /
  **Apply** / **Update** / **Install again** (the same version once more, also after a cut-off install). Before any change Setup copies itself to `Program Files\Domain OS\Setup\DomainOS-Setup.exe`.
- **Check:** the last result of `Check-DomainOS.ps1`; **Check** (quick), **Full** (with DISM and sfc), **Archive**
  (`Support-Archive.ps1`), **Drivers guide**, **What's new**.
- **Update:** the channel (Stable / Test; Test needs the tester key, Toolbox's setting). A newer Domain OS package
  of the channel is downloaded, checked and installed with the options of last time, without a new exe. Setup's own
  update (`"setup"` entry, only when its `setup_version` is newer) downloads the exe, checks it, writes it to
  `Program Files\Domain OS\Setup` and starts it with `--update`.

Packages (2.0.0). Each update list has a `"domainos"` entry: `{version, url, sha256, size, notes_en, notes_ru,
builds}` (+ `sealed`, `token` in the test list, the same rules as `"setup"`). The file `domainos-<version>.pkg` is
the payload `tools-pack.py` writes (`build.sh` puts it into `out/`); a test one is sealed with the tester key
(`domainos-<version>.bin`). At start Setup reads the lists; when the channel's package is newer than the payload it
loaded, Install downloads only that package (size + SHA-256 against the signed list, then the payload's own SHA-256
and the version of its `setup-plan.json`), loads it in memory and installs it; a package with options the window did
not show stops on the options page first. Offline: the payload inside. The installed package is kept in
`Program Files\Domain OS\Setup\domainos.pkg` with `PackageSha256` / `PackageVersion` in `HKLM\SOFTWARE\Domain
OS\Setup` and loaded again only when the hash matches, so Check, Undo and Apply use that version's files. Each install
writes `Channel` (stable / test) there; from test back to stable the newest stable version is offered even with a
lower number. `"setup".version` stays the newest Domain OS of the list (Toolbox 2.1.2 shows it as its Domain OS
card); Setup 2.0.0 reads only `"setup_version"` of it. `DOS_CHANNEL=test setup/build.sh` marks a test payload.
- **Undo:** `Undo-DomainOS.ps1` from Setup's own files, after a confirmation tick.

At sign-in a task runs `--build-check`: after a Windows update (another build or update number) Setup opens with
**Install again** and the same options; **Not now** is remembered for that build. Nothing is installed as loose
scripts: the files a run needs are unpacked into `Program Files\Domain OS\Setup` and deleted when the window closes;
the one script that stays is `Program Files\Domain OS\DomainOS-Menu.ps1` (right-click menu).

Command line: `--silent --options default|all|a,b,c [--channel stable|test]` (exit 0 installed, 1 stopped, 2 a
check says no, 3 a bad argument or a damaged file, 4 `--channel` could not read the list or load the package; without
`--channel` the payload inside is installed) and `--silent --undo` (exit 0 complete, 1 not complete, 2 nothing saved).

| Path | What |
|---|---|
| `src/setup.cpp` | the program: PC check, options, install, check, update, undo, the silent modes |
| `src/light.h` | the living background of the window (the light of domainos.dev), Direct3D 11, two passes; it stands still without focus, on battery, without Windows' animation effects and without a graphics card |
| `src/spectrum.h` | the spectrum strips, moved by the clock of the background |
| `src/field.h` | the picture of the window: one particle per change of the plan, as a strip (options) or as the mark (install, check, undo) |
| `res/` | icon, manifest (requires administrator), version resource (`setup.rc` embeds the payload) |
| `tools-pack.py` | packs the `playbook/` folder into the payload the exe carries |
| `build.sh` | the build, see below |
| `VERSION` | Setup's own version |
| `lab/` | Wine checks: `setuplab.sh` clicks through the pages for screenshots, `buildcheck.sh` the Windows update offer, `channels.sh` the update lists |

Build (Linux, llvm-mingw 20260922 in `$MINGW` or the default path in the script):

    setup/build.sh           # setup/out/DomainOS-Setup.exe and setup/out/domainos-<version>.pkg

The build runs `tools/gen-expected.py` and `tools/gen-setup.py` and needs the Toolbox exe as
`playbook/Executables/DomainScheduler.exe`. The window reuses the Toolbox look (Dear ImGui, DirectX 11, the Toolbox
theme and fonts). Wine has no PowerShell 5.1, so the install itself is tested on Windows:
`.github/workflows/setup.yml` builds the exe and runs install, update and undo on a Windows runner
(`tests/ci/RoundTrip.ps1 -Setup`). That exe is a test artifact; the released one is built and attested by `.github/workflows/setup-release.yml` with the attested Toolbox inside, and attests the package next to it. `tools/add-setup.py` puts a
built exe into the stable or the sealed test update list, `tools/add-domainos.py` a package.

## The window test

`tests/ci/window_lab.py` builds this Setup with `DOS_UITRACE` (it writes the texts and controls of every frame to a file;
the released program has none of it), a package and update lists signed with throwaway keys. `tests/ci/window_test.py`
uses that program on a disposable Windows runner with the real mouse, in English and Russian: every section, a refused
edition, a damaged download, Setup's own update, the test channel and back, Undo. Results and pictures: the workflow
"Domain OS Setup", artifacts `window-en` and `window-ru`.
