---
id: "setup-2-1-1"
title: "Domain OS Setup (28.12.2026, test)"
section: "versions"
area: "setup"
order: 10
summary: "Install again."
sources: ["CHANGELOG.md"]
generated: true
---

- **Install again.** With the same version on the PC and no option changed, the button of the Options tab was grey: an install with failed steps could only be repeated with `--silent`. It now says **Install again** and runs the whole install once more with the same options. The state from before Domain OS stays saved.
- **An install that was cut off** is named as such ("The install did not finish") and is repeated with the same button.
- **The page "Stopped"** has **Install again**: the PC check runs first, then the install. Not shown for a Windows edition that is not supported.
- **Check:** with a mismatch in something Domain OS set, **Install again** leads to the summary of the options. A mismatch of Windows itself, of security or of the hardware does not show it.
