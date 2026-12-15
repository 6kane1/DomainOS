# setup/ - Domain OS Setup

Domain OS Setup is the one way to install, check, update and undo Domain OS. One exe, `DomainOS-Setup.exe` (the file
name carries no number), with the playbook inside. Setup has its own version, `setup/VERSION` (now 1.0.0); the Domain
OS version it installs is `<Version>` in `playbook/playbook.conf`. The window shows both. User-facing description:
the [README](../README.md#domain-os-setup).

The window has four sections:

- **Setup:** the PC check (Windows 11 Pro 25H2 / 26H2, administrator, no restart pending, disk space, internet, power,
  an earlier Domain OS), the options of `playbook.conf` with Setup's own titles and descriptions, **Install** /
  **Apply** / **Update**. Before any change Setup copies itself to `Program Files\Domain OS\Setup\DomainOS-Setup.exe`.
- **Check:** the last result of `Check-DomainOS.ps1`; **Check** (quick), **Full** (with DISM and sfc), **Archive**
  (`Support-Archive.ps1`), **Drivers guide**, **What's new**.
- **Update:** the signed stable list and, with the tester key (Toolbox's setting), the sealed test list; a download
  is used only when its SHA-256 matches; the new exe is started with `--update` and installs with the options of
  this PC.
- **Undo:** `Undo-DomainOS.ps1` from Setup's own files, after a confirmation tick.

At sign-in a task runs `--build-check`: after a Windows update (another build or update number) Setup opens with
**Install again** and the same options; **Not now** is remembered for that build. Nothing is installed as loose
scripts: the files a run needs are unpacked into `Program Files\Domain OS\Setup` and deleted when the window closes;
the one script that stays is `Program Files\Domain OS\DomainOS-Menu.ps1` (right-click menu).

Command line: `--silent --options default|all|a,b,c` (exit 0 installed, 1 stopped, 2 a check says no, 3 a bad
argument or a damaged file) and `--silent --undo` (exit 0 complete, 1 not complete, 2 nothing saved).

| Path | What |
|---|---|
| `src/setup.cpp` | the program: PC check, options, install, check, update, undo, the silent modes |
| `res/` | icon, manifest (requires administrator), version resource (`setup.rc` embeds the payload) |
| `tools-pack.py` | packs the `playbook/` folder into the payload the exe carries |
| `build.sh` | the build, see below |
| `VERSION` | Setup's own version |
| `lab/` | Wine checks: `setuplab.sh` clicks through the pages for screenshots, `buildcheck.sh` the Windows update offer, `channels.sh` the update lists |

Build (Linux, llvm-mingw 20260922 in `$MINGW` or the default path in the script):

    setup/build.sh           # setup/out/DomainOS-Setup.exe

The build runs `tools/gen-expected.py` and `tools/gen-setup.py` and needs the Toolbox exe as
`playbook/Executables/DomainScheduler.exe`. The window reuses the Toolbox look (Dear ImGui, DirectX 11, the Toolbox
theme and fonts). Wine has no PowerShell 5.1, so the install itself is tested on Windows:
`.github/workflows/setup.yml` builds the exe and runs install, update and undo on a Windows runner
(`tests/ci/RoundTrip.ps1 -Setup`). That exe is a test artifact; the released one is built and attested by `.github/workflows/setup-release.yml` with the attested Toolbox inside. `tools/add-setup.py` puts a
built exe into the stable or the sealed test update list.
