---
id: "playbook-2-1-1"
title: "Playbook 2.1.1"
section: "versions"
area: "playbook"
order: 120
summary: "Notifications off is off by default."
sources: ["CHANGELOG.md"]
generated: true
---

- **Notifications off** is off by default.
- The Distributed Link Tracking Client (TrkWks) is put back and set to automatic again: 1.6.7-2.1.0 removed it. On such PCs its saved registration is put back; it starts after the restart.
- Up to 2.1.1 (before the evening of 18.11.2026) the playbook removed the Microsoft Store Spotify together with the advertising stubs and blocked its return. Spotify is no longer removed; the block is lifted on install.
- Up to 2.1.1, `%ProgramData%\Domain OS`, where the state for Undo is saved, had no permissions of its own; a failed state save did not stop the install; Undo was installed last; the driver guide opened with administrator rights. Now the folder gets its own permissions (only administrators can change it) and an existing one is repaired; saved files are used only when an administrator account or Windows wrote them; a failed save stops the install before any change; Undo is installed right after the save; the guide opens with normal rights.
