---
id: "playbook-2-5-17"
title: "Changes of Windows (25.12.2026, test)"
section: "versions"
area: "playbook"
order: 50
summary: "Check, \"Hardware and stability\", four read-only checks more: live kernel dumps (a driver hung and was restarted without a blue screen), drive errors and resets (disk 7 / 11 / 51 / 153, storage driver 129, Ntfs 55 / 98..."
sources: ["CHANGELOG.md"]
generated: true
---

- **Check, "Hardware and stability"**, four read-only checks more: live kernel dumps (a driver hung and was restarted without a blue screen), drive errors and resets (disk 7 / 11 / 51 / 153, storage driver 129, Ntfs 55 / 98 / 140), debugging modes left on (Driver Verifier, test signing, driver signature checks off, kernel debugging, safe mode), and the Diagnostic Policy Service: with it off Windows records no hardware errors (WHEA), so an empty log is no longer reported as "none".
- What Domain OS changes in Windows is the same as in 2.5.16.
