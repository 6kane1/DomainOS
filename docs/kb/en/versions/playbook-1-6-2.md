---
id: "playbook-1-6-2"
title: "Playbook 1.6.2"
section: "versions"
area: "playbook"
order: 200
summary: "1.5.7-1.6.0 turned the hypervisor start off when virtualization was off in the BIOS (if virtualization was switched on later, memory integrity and VBS would silently not start)."
sources: ["CHANGELOG.md"]
generated: true
---

- 1.5.7-1.6.0 turned the hypervisor start off when virtualization was off in the BIOS (if virtualization was switched on later, memory integrity and VBS would silently not start). The step is gone; installing 1.6.2 or later puts the previous value back.
