---
id: "setup-2-0-0"
title: "Setup 2.0.0 (17.12.2026, not released yet)"
section: "versions"
area: "setup"
order: 20
summary: "Domain OS comes as packages."
sources: ["CHANGELOG.md"]
generated: true
---

- **Domain OS comes as packages.** Setup 1.0.0 carried only the Domain OS of its build: a new Domain OS meant a new `DomainOS-Setup.exe`, which the Update section downloaded and started with `--update`. Setup 2.0.0 reads the `"domainos"` entry of the signed lists and downloads only the package (`domainos-<version>.pkg`), checked by size and SHA-256; Setup itself updates rarely, by `"setup_version"`.
- **Channels.** 1.0.0 offered the newest of the stable and the test list with the tester key (**Test on / Test off**). 2.0.0 has an explicit **Stable / Test** choice, records the channel of each install (`HKLM\SOFTWARE\Domain OS\Setup`, `Channel`) and offers the newest stable version when moving from test back to stable, also with a lower number; 1.0.0 stopped with "A newer version is installed".
- `--silent --channel stable|test` (exit code 4 when the list or the package does not load). Without it `--silent` installs the payload inside, as 1.0.0 did.
- Check, Undo and Apply use the files of the installed version (the kept package); 1.0.0 used the payload inside the exe.
