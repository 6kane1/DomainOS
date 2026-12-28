---
id: "playbook-2-5-18"
title: "Changes of Windows (28.12.2026, test)"
section: "versions"
area: "playbook"
order: 60
summary: "Check, graphics card: a live dump is named by the stop code in its header (0x141 a part of the card was reset, 0x117 the whole card); a report asked for with a key and a monitor without a picture (0x1A8) no longer cou..."
sources: ["CHANGELOG.md"]
generated: true
---

- **Check, graphics card:** a live dump is named by the stop code in its header (0x141 a part of the card was reset, 0x117 the whole card); a report asked for with a key and a monitor without a picture (0x1A8) no longer count as a hang. The NVIDIA driver's own events are read by number and text, among them 111 (the card's extra power is missing), a card that dropped off the bus, video memory errors and heat. Rows less than 30 seconds apart are one incident; an error that a game can cause counts from the second incident in a week.
- **Check, unexpected shutdowns:** each says what the PC was doing: running, asleep, hibernating, in a Fast Startup, or reset by the hardware watchdog. One stop is counted once (Kernel-Power 41 and EventLog 6008 were counted as two). New: how Windows started last, with a warning when it has not started in full since Domain OS was applied, and failed Fast Startups, resumes and firmware faults of 30 days.
- **Check, USB and Bluetooth dropouts (14 days):** devices that are gone and back within 10 seconds three times or more, that could not start, errors of the USB controller and of the Bluetooth adapter. All new checks only read logs and the first bytes of dump files.
- **`svc-no-sensors` leaves the capture service alone** (`BcastDVRUserService`): it is no sensor. An update puts it back where the option had switched it off.
