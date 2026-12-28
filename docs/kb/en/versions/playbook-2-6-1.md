---
id: "playbook-2-6-1"
title: "Changes of Windows (28.12.2026)"
section: "versions"
area: "playbook"
order: 60
summary: "SysMain starts during the install."
sources: ["CHANGELOG.md"]
generated: true
---

- **SysMain starts during the install.** It was only set back to Automatic, so on a PC where another tweak had switched it off it stood still until the restart. If it cannot start, the install goes on and the reason is in `setup.log`.
- **Check says why SysMain does not run:** a service it depends on is off (`FileInfo`, with the command that puts it back), its start type is changed, or it is set to Automatic and something stops it.
