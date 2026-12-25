---
id: "toolbox-1-12-0"
title: "Toolbox 1.12.0"
section: "versions"
area: "toolbox"
order: 230
summary: "Toolbox 1.6-1.11 had optional \"test mode\" switches that traded protection for speed: memory integrity / VBS / hypervisor off, Spectre and Meltdown workarounds off, exploit-protection defaults off, Defender and SmartSc..."
sources: ["CHANGELOG.md"]
generated: true
---

- Toolbox 1.6-1.11 had optional "test mode" switches that traded protection for speed: memory integrity / VBS / hypervisor off, Spectre and Meltdown workarounds off, exploit-protection defaults off, Defender and SmartScreen policies off. Off by default, switched on only by hand. Removed in 1.12.0; every start and the factory reset put back the values saved before any of them was switched on.
- Toolbox test builds before 1.12.0 could add the running game's exe to Defender's exclusions while it ran. Removed: Toolbox only takes off exclusions such a build left behind (at every start and exit); it never adds any.
