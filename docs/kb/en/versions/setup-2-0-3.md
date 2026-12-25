---
id: "setup-2-0-3"
title: "Domain OS Setup (25.12.2026, test)"
section: "versions"
area: "setup"
order: 10
summary: "The window always names the Domain OS version."
sources: ["CHANGELOG.md"]
generated: true
---

- **The window always names the Domain OS version.** The title bar shows it with its channel on every page, and during an update both numbers, for example `Domain OS 2.5.2 > 2.5.16 (test)`. The download, the install, Done and the Check tab name it in their text too. Before, an update ran from the download to the check after the restart without naming the version once.
- After the restart the Options tab opens the options. Before, it showed the PC check until Next was pressed.
- After its own update Setup keeps the language it was started with (`--lang`).
- The window itself is tested on every change: a script on a disposable Windows clicks through every section, reads every frame and fails when the version is missing.
