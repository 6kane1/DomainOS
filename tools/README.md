# tools/ - build and release helpers

Scripts the build, the tests and the release use. None of them runs on a user's PC except `DomainOS-Report.ps1`.

| File | What |
|---|---|
| `gen-expected.py` | writes `playbook/Executables/expected.json`, the list of every change the check (Setup's Check section and the last install step) compares the PC with (file and line of each) |
| `gen-setup.py` | writes `playbook/Executables/setup-plan.json`, the plan Domain OS Setup runs from the task files (through `playbook/Executables/Run-Setup.ps1`) |
| `gen-kb.py` | writes the generated parts of the knowledge base (`docs/kb/*/reference`, `check`, `versions`) from the task files, `expected.json`, `Check-DomainOS.ps1` and the changelogs; see [docs/kb](../docs/kb/README.md) |
| `kb-site.py`, `kb-site/` | renders the knowledge base into site pages (`--out <folder> --site <site checkout>`) |
| `kb-discord.py` | posts the knowledge base sections to a Discord forum (`--dry` shows what it would post) |
| `psparse/` | PowerShell syntax check of every playbook script (.NET; `dotnet run --project tools/psparse -- <files>`) |
| `make-sbom-native.py` | SPDX 2.3 SBOM of the native Toolbox exe (crates, Dear ImGui, fonts, build tools); used by `toolbox-build.yml` |
| `make-sbom.ps1` | the same for the old C# Toolbox (1.16.x), kept for its releases |
| `sign-feed.sh` | signs the update feeds (ECDSA P-256 over SHA-256); the key stays on the author's PC |
| `publish-test-build.py`, `add-test-playbook.py` | put a Toolbox or playbook test build into the sealed test feed |
| `add-setup.py` | puts `DomainOS-Setup.exe` into an update list: `--stable` (public release, `stable-native.json`) or `--test` (sealed with the tester key, private test repository); the entry carries `setup_version` (Setup's own, read by Setup 2.0.0+) and `version` (the newest Domain OS that Setup gets: read by Toolbox 2.1.2 and Setup 1.x) |
| `add-domainos.py` | puts a Domain OS package (`setup/out/domainos-<version>.pkg`) into an update list as `"domainos"`: `--stable [--upload]` (release `v<version>` of 6kane1/DomainOS) or `--test <tag>` (sealed with the tester key, DomainOS-test pre-release); moves `"setup".version` to it when that Setup is 2.0.0+; re-signs the list with `sign-feed.sh`; never prints the key or token |
| `DomainOS-Report.ps1` | a tester's report: measurement, Toolbox log, last Check report and PC basics in one zip |

`gen-expected.py`, `gen-setup.py` and `gen-kb.py` run from anywhere (`python3 tools/gen-expected.py`);
`setup/build.sh` runs `gen-expected.py` and `gen-setup.py` before it packs the playbook into `DomainOS-Setup.exe`. The release scripts need the gh-pages checkout (`--site`) and a key, and print
what they would change with `--dry` where offered.
