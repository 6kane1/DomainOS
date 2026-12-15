---
id: "updates"
title: "Windows Update"
section: "reference"
area: "updates"
order: 3
summary: "Feature-update hold, drivers from Windows Update, preview builds, Delivery Optimization."
sources: ["playbook/Configuration/Tasks/"]
generated: true
---

Feature-update hold, drivers from Windows Update, preview builds, Delivery Optimization.

Cards: 8

| Change | Set to | Option |
|---|---|---|
| [TargetReleaseVersion (WindowsUpdate)](kb:reference/reg-targetreleaseversion) | `1` (REG_DWORD) | updates-no-feature |
| [ProductVersion (WindowsUpdate)](kb:reference/reg-productversion) | `Windows 11` (REG_SZ) | updates-no-feature |
| [TargetReleaseVersionInfo (WindowsUpdate)](kb:reference/reg-targetreleaseversioninfo) | `26H2` (REG_SZ) | updates-no-feature |
| [ExcludeWUDriversInQualityUpdate (WindowsUpdate)](kb:reference/reg-excludewudriversinqualityupdate) | `1` (REG_DWORD) | updates-no-drivers |
| [SearchOrderConfig (DriverSearching)](kb:reference/reg-searchorderconfig) | `0` (REG_DWORD) | updates-no-drivers |
| [AllowBuildPreview (PreviewBuilds)](kb:reference/reg-allowbuildpreview) | `0` (REG_DWORD) | always |
| [EnableExperimentation (PreviewBuilds)](kb:reference/reg-enableexperimentation) | `0` (REG_DWORD) | always |
| [DODownloadMode (DeliveryOptimization)](kb:reference/reg-dodownloadmode) | `0` (REG_DWORD) | always |
