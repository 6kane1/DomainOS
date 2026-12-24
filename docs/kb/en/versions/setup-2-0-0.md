---
id: "setup-2-0-0"
title: "Domain OS Setup (17.12.2026, test)"
section: "versions"
area: "setup"
order: 30
summary: "Domain OS comes as packages."
sources: ["CHANGELOG.md"]
generated: true
---

- **Domain OS comes as packages.** The first Setup carried only the Domain OS of its build: a new Domain OS meant a new `DomainOS-Setup.exe`, which the Update section downloaded and started with `--update`. Setup now reads the `"domainos"` entry of the signed lists and downloads only the package (`domainos-<version>.pkg`), checked by size and SHA-256; Setup itself updates rarely, by `"setup_version"`.
- **Channels.** The first Setup offered the newest of the stable and the test list with the tester key (**Test on / Test off**). Setup now has an explicit **Stable / Test** choice, records the channel of each install (`HKLM\SOFTWARE\Domain OS\Setup`, `Channel`) and offers the newest stable version when moving from test back to stable, also with a lower number; the first Setup stopped with "A newer version is installed".
- `--silent --channel stable|test` (exit code 4 when the list or the package does not load). Without it `--silent` installs the payload inside, as before.
- Check, Undo and Apply use the files of the installed version (the kept package); the first Setup used the payload inside the exe.
