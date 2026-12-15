---
id: "playbook-2-1-0"
title: "Playbook 2.1.0"
section: "versions"
area: "playbook"
order: 120
summary: "Windows 11 25H2 and 26H2."
sources: ["CHANGELOG.md"]
generated: true
---

- Windows 11 25H2 and 26H2. 24H2 is no longer supported: its security updates have ended.
- The Domain OS app never lowers Windows or background programs.
- 1.4.0-2.1.0 set a Domain OS desktop picture themselves. Installed over them, the original is taken from the state those versions saved before their first change; if it is gone, Undo sets the Windows default picture.
