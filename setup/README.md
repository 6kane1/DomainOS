# setup/ - Domain OS Setup (in testing)

Domain OS Setup, our own installer, is in testing: invited testers run it, it is **not released**. The public way to
install Domain OS stays AME Wizard with `Domain-OS-<version>.apbx`; Check Domain OS and Undo Domain OS are in
Start > Domain OS (see the [README](../README.md#how-to-use)).

What this folder holds: one exe, `DomainOS-Setup-<version>.exe`, with the playbook inside. It checks the PC, shows
the options of `playbook.conf`, runs the playbook through `playbook/Executables/Run-Setup.ps1` (the plan
`setup-plan.json` is written by `tools/gen-setup.py`) and runs the quick check after the restart. The window reuses
the Toolbox look (Dear ImGui, DirectX 11, the Toolbox theme and fonts).

| Path | What |
|---|---|
| `src/setup.cpp` | the program: PC check, options, install, the check after the restart |
| `res/` | icon, manifest, version resource (`setup.rc` embeds the payload) |
| `tools-pack.py` | packs the `playbook/` folder into the payload the exe carries |
| `build.sh` | the build, see below |
| `lab/` | Wine checks: `setuplab.sh` clicks through the pages for screenshots |

Build (Linux, llvm-mingw 20260922 in `$MINGW` or the default path in the script):

    setup/build.sh           # setup/out/DomainOS-Setup-<version>.exe

The build needs the Toolbox exe as `playbook/Executables/DomainScheduler.exe`. Wine has no PowerShell 5.1, so the
install itself is tested on Windows only. What testers run is newer than this folder; it comes to `main` with the
release of Setup.
