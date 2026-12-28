---
id: "index"
title: "Check results"
section: "check"
order: 0
summary: "What each WARN and FAIL of the Domain OS check means and what to do about it."
sources: ["playbook/Executables/Check-DomainOS.ps1"]
generated: true
---

The check (the Check section of Domain OS Setup) only reads and changes nothing. Statuses: PASS as expected, INFO for your information, SKIP not on this PC or not chosen, WARN worth a look (not a Domain OS failure), FAIL differs from what Domain OS set, or broken. One page per kind of WARN and FAIL.

| Area | Result | Status |
|---|---|---|
| Domain OS | [List of expected changes cannot be read](kb:check/dos-the-list-of-expected-changes-expected-json-canno) | FAIL |
| Expected changes | [Registry value differs](kb:check/changes-path-name) | WARN/FAIL |
| Expected changes | [Registry key differs](kb:check/changes-path-key) | WARN/FAIL |
| Expected changes | [Service still registered](kb:check/changes-service-name) | FAIL |
| Expected changes | [Service start type differs](kb:check/changes-service-name-start-type) | WARN/FAIL |
| Expected changes | [Service running state differs](kb:check/changes-service-name-running) | WARN/FAIL |
| Expected changes | [Scheduled task state differs](kb:check/changes-task-path) | FAIL |
| Expected changes | [List of installed apps cannot be read](kb:check/changes-installed-apps) | WARN |
| Expected changes | [List of apps for new accounts cannot be read](kb:check/changes-apps-for-new-accounts) | WARN |
| Expected changes | [Removed app is back](kb:check/changes-app-pat) | WARN/FAIL |
| Script results | [Active power plan is not Domain OS](kb:check/scripts-active-power-plan) | WARN/FAIL |
| Script results | [Hibernation is still on](kb:check/scripts-hibernation-hibernateenabled) | FAIL |
| Script results | [Windows component not removed](kb:check/scripts-windows-component-g-g) | WARN |
| Script results | [Toolbox autostart task missing or wrong](kb:check/scripts-toolbox-autostart-task-domainscheduler) | FAIL |
| Script results | [Toolbox program file missing](kb:check/scripts-toolbox-program) | FAIL |
| Expected changes | [Options not recorded: some items cannot be checked](kb:check/changes-undecided-item-s-depend-on-options-and-the-chose) | WARN |
| Domain OS data folder | [Domain OS data folder is missing](kb:check/folder-apply-the-playbook-it-creates) | FAIL |
| Domain OS data folder | [Data folder is a link or a file](kb:check/folder-remove-it-and-install-domain) | FAIL |
| Domain OS data folder | [Data folder has an untrusted owner](kb:check/folder-d-owner) | FAIL |
| Domain OS data folder | [Data folder inherits permissions](kb:check/folder-d-inheritance) | FAIL |
| Domain OS data folder | [Required permission missing on the data folder](kb:check/folder-need-need) | FAIL |
| Domain OS data folder | [Other accounts can write to the data folder](kb:check/folder-d-write-rights) | FAIL |
| Domain OS data folder | [Link inside the data folder](kb:check/folder-link-inside-the-data-folder-fullname) | FAIL |
| Domain OS data folder | [Other accounts can write to a file in the data folder](kb:check/folder-write-rights-on-fullname) | FAIL |
| Domain OS data folder | [File in the data folder has a foreign owner](kb:check/folder-fullname-belongs-to-o) | WARN |
| Domain OS data folder | [Permissions of a file in the data folder cannot be read](kb:check/folder-fullname) | WARN |
| Undo Domain OS | [Saved state for Undo missing or unusable](kb:check/undo-saved-state-f) | FAIL |
| Undo Domain OS | [Domain OS Setup copy in Program Files](kb:check/undo-domain-os-setup) | FAIL |
| Undo Domain OS | [Undo allow-list is incomplete](kb:check/undo-undo-s-allow-list-does-not-cover-everything-the) | FAIL |
| Undo Domain OS | [Undo allow-list contains Domain OS' own record](kb:check/undo-undo-s-allow-list-lists-domain-os-own-record) | FAIL |
| Undo Domain OS | [Undo dry run did not finish](kb:check/undo-dry-run-of-undo-whatif) | WARN |
| Undo Domain OS | [Undo dry run reports a problem](kb:check/undo-undo-dry-run) | WARN/FAIL |
| Domain OS scheduled tasks | [Domain OS tasks cannot be read](kb:check/tasks-domain-os) | WARN |
| Domain OS scheduled tasks | [Domain OS task registered wrongly](kb:check/tasks-domain-os-taskname) | FAIL |
| Domain OS scheduled tasks | [Upkeep task missing or disabled](kb:check/tasks-domain-os-p) | WARN |
| Domain OS scheduled tasks | [Weekly upkeep has not run for 30 days](kb:check/tasks-weekly-upkeep-last-run) | WARN |
| Domain OS scheduled tasks | [Domain Net left over](kb:check/tasks-domain-net-left-over) | WARN |
| Domain OS scheduled tasks | [Left-over one-time task](kb:check/tasks-left-over-task-n) | WARN |
| Domain OS scheduled tasks | [Toolbox autostart wrong or missing](kb:check/tasks-toolbox-autostart-domainscheduler) | FAIL |
| Domain OS scheduled tasks | [Toolbox is not installed](kb:check/tasks-domain-os-toolbox) | FAIL |
| Installed version and logs | [Applied version differs from the check](kb:check/install-version-applied-last-history-log) | WARN |
| Installed version and logs | [Last install did not finish](kb:check/install-the-last-install-did-not-finish) | WARN |
| Installed version and logs | [Undo did not finish](kb:check/install-undo-did-not-finish) | WARN |
| Installed version and logs | [Chosen options not recorded](kb:check/install-options-chosen-at-the-install) | WARN |
| Installed version and logs | [FAILED line in install.log](kb:check/install-install-log-last-install) | FAIL |
| Installed version and logs | [Earlier setting not put back](kb:check/install-install-log-an-earlier-setting-was-not-put-back) | WARN |
| Installed version and logs | [Runtime install failed](kb:check/install-runtimes-log-last-run) | WARN |
| Installed version and logs | [Error event of a Domain OS program](kb:check/install-event-providername-id-at-timecreated) | WARN |
| Installed version and logs | [Event logs cannot be read](kb:check/install-event-logs) | WARN |
| Good to know | [Windows held on 26H2 near the end of its updates](kb:check/notes-windows-is-held-on-26h2) | WARN |
| Security | [Microsoft Defender status cannot be read](kb:check/security-microsoft-defender) | FAIL |
| Security | [Defender real-time protection is off](kb:check/security-microsoft-defender-real-time-protection) | FAIL |
| Security | [Tamper Protection is off](kb:check/security-tamper-protection) | WARN |
| Third-party tweaks | [MMCSS NoLazyMode is set](kb:check/tweaks-mmcss-nolazymode) | WARN |
| Third-party tweaks | [ForceForegroundBoostDecay is set](kb:check/tweaks-forceforegroundboostdecay) | WARN |
| Third-party tweaks | [Long DPC threshold left from Domain OS 2.5.4/2.5.5](kb:check/tweaks-left-from-domain-os-2-5-4-2-5-5) | WARN |
| Third-party tweaks | [Threaded DPCs are switched off](kb:check/tweaks-threaddpcenable) | WARN |
| Third-party tweaks | [Per-processor clock tick switched off](kb:check/tweaks-enablepercpuclocktickscheduling) | WARN |
| Third-party tweaks | [CacheAwareScheduling has bit 0x10](kb:check/tweaks-cacheawarescheduling) | WARN |
| Third-party tweaks | [Global timer resolution requests are on](kb:check/tweaks-globaltimerresolutionrequests) | WARN |
| Third-party tweaks | [Mouse or keyboard input queue made small](kb:check/tweaks-the-queue-only-fills-when) | WARN |
| Third-party tweaks | [Spectre / Meltdown protection switched off](kb:check/tweaks-processor-security-workarounds-featuresettingsov) | WARN |
| Third-party tweaks | [Vulnerable driver blocklist is off](kb:check/tweaks-windows-list-of-vulnerable-drivers-vulnerabledri) | WARN |
| Third-party tweaks | [Processor power setting changed (plugged in)](kb:check/tweaks-p-plugged-in) | WARN |
| Third-party tweaks | [SysMain is not running](kb:check/tweaks-sysmain-service) | WARN |
| Third-party tweaks | [Memory compression is off](kb:check/tweaks-memory-compression) | WARN |
| Third-party tweaks | [Prefetcher reduced](kb:check/tweaks-enableprefetcher) | WARN |
| Third-party tweaks | [Superfetch value invalid or off](kb:check/tweaks-enablesuperfetch) | WARN |
| Third-party tweaks | [Page file cleared at shutdown](kb:check/tweaks-clearpagefileatshutdown) | WARN |
| Third-party tweaks | [Page file missing or too small](kb:check/tweaks-page-file) | WARN |
| Third-party tweaks | [Memory cleaner found](kb:check/tweaks-memory-cleaners) | WARN |
| Third-party tweaks | [Several network boosters running](kb:check/tweaks-network-boosters-running-at-the-same-time) | WARN |
| Third-party tweaks | [RSS limited to one core](kb:check/tweaks-maxnumrsscpus) | WARN |
| Third-party tweaks | [FastSendDatagramThreshold is too low](kb:check/tweaks-fastsenddatagramthreshold) | WARN |
| Third-party tweaks | [Receive-side scaling is off](kb:check/tweaks-receive-side-scaling-global) | WARN |
| Third-party tweaks | [Boot timer tweaks in bcdedit](kb:check/tweaks-boot-timer-tweaks-bcdedit) | WARN |
| Third-party tweaks | [SSD TRIM is off](kb:check/tweaks-ssd-trim-ntfs) | WARN |
| Windows health | [Component store is not healthy](kb:check/health-component-store-dism-checkhealth) | WARN/FAIL |
| Windows health | [System file check found a problem](kb:check/health-system-files-sfc-verifyonly) | WARN/FAIL |
| Windows health | [Device without a driver](kb:check/health-device-without-a-driver-name) | WARN |
| Windows health | [Device with a problem](kb:check/health-device-with-a-problem-name) | WARN |
| Windows health | [Device list cannot be read](kb:check/health-devices) | WARN |
| Windows health | [Restart pending](kb:check/health-restart-pending) | WARN |
| Windows health | [Windows Update service disabled or removed](kb:check/health-windows-update-service) | FAIL |
| Windows health | [No successful Windows Update for 14 days](kb:check/health-settings-windows-update) | WARN |
| Windows health | [Windows Update history cannot be read](kb:check/health-windows-update-history) | WARN |
| Windows health | [Disks cannot be read](kb:check/health-disks) | WARN |
| Windows health | [Disk health problem](kb:check/health-disk-name) | WARN/FAIL |
| Windows health | [Little free space on the system drive](kb:check/health-free-space-on-systemdrive) | WARN/FAIL |
| Windows health | [Free space cannot be read](kb:check/health-free-space) | WARN |
| Windows health | [Blue screens in the last 7 days](kb:check/health-blue-screens-7-days) | FAIL |
| Windows health | [Unexpected shutdowns in the last 7 days](kb:check/health-unexpected-shutdowns-7-days) | WARN |
| Windows health | [Shutdown history cannot be read](kb:check/health-shutdown-history) | WARN |
| Windows health | [Windows has not started in full since Domain OS was applied](kb:check/health-last-start-of-windows) | WARN |
| Windows health | [Faults of sleep, Fast Startup or the firmware](kb:check/health-sleep-fast-startup-and-firmware-faults-30-days) | WARN |
| Windows health | [Start history cannot be read](kb:check/health-start-history) | WARN |
| Windows health | [Event logs cannot be read](kb:check/health-event-logs) | WARN |
| Hardware and stability | [Hangs without a blue screen (live dumps)](kb:check/hardware-hangs-without-a-blue-screen-live-dumps-7-days) | WARN |
| Hardware and stability | [Live dumps cannot be read](kb:check/hardware-live-dumps) | WARN |
| Hardware and stability | [Drive errors and resets](kb:check/hardware-drive-errors-and-resets-7-days) | WARN |
| Hardware and stability | [Drive errors cannot be read](kb:check/hardware-drive-errors) | WARN |
| Hardware and stability | [Debugging modes left on](kb:check/hardware-debugging-modes-left-on) | WARN |
| Hardware and stability | [Debugging modes cannot be read](kb:check/hardware-debugging-modes) | WARN |
| Hardware and stability | [USB or Bluetooth devices keep dropping out](kb:check/hardware-usb-and-bluetooth-dropouts-14-days) | WARN |
| Hardware and stability | [Diagnostic Policy Service is off](kb:check/hardware-diagnostic-policy-service-dps) | WARN |
| Hardware and stability | [Fatal hardware errors](kb:check/hardware-fatal-hardware-errors-kind) | FAIL |
| Hardware and stability | [Hardware errors (corrected)](kb:check/hardware-hardware-errors-kind) | WARN |
| Hardware and stability | [Hardware error log cannot be read](kb:check/hardware-hardware-errors-whea) | WARN |
| Hardware and stability | [Graphics driver errors and resets](kb:check/hardware-graphics-driver-errors-and-resets-7-days) | WARN |
| Hardware and stability | [Graphics driver events cannot be read](kb:check/hardware-graphics-driver-resets) | WARN |
| Hardware and stability | [Graphics card on fewer PCIe lanes (NVIDIA)](kb:check/hardware-pcie-lanes-f) | WARN |
| Hardware and stability | [Graphics card on fewer PCIe lanes](kb:check/hardware-pcie-link-name) | WARN |
| Hardware and stability | [PCIe link cannot be read](kb:check/hardware-pcie-link-of-the-graphics-card) | WARN |
| Hardware and stability | [Resizable BAR is off (NVIDIA)](kb:check/hardware-resizable-bar-nvidia) | WARN |
| Hardware and stability | [Memory in single channel](kb:check/hardware-memory-channels) | WARN |
| Hardware and stability | [Memory runs below its rated speed](kb:check/hardware-memory-speed) | WARN |
| Hardware and stability | [Memory information cannot be read](kb:check/hardware-memory) | WARN |
| Hardware and stability | [Hardware GPU scheduling supported but off](kb:check/hardware-hardware-accelerated-gpu-scheduling-name) | WARN |
| Hardware and stability | [Monitor on the built-in graphics](kb:check/hardware-monitor-connection) | WARN |
| Hardware and stability | [Laptop in a power saving mode](kb:check/hardware-laptop-power-mode) | WARN |
| Hardware and stability | [Processor slowed down by firmware](kb:check/hardware-processor-slowdowns-by-firmware-7-days) | WARN |
| Domain OS | [Check runs without administrator rights](kb:check/dos-administrator-rights) | FAIL |
| Domain OS | [expected.json is from another playbook version](kb:check/dos-expected-json-belongs-to-this-playbook) | FAIL |
| Domain OS | [Task file changed after expected.json was generated](kb:check/dos-expected-json-matches-name) | FAIL |
| Domain OS | [Chosen options were not recorded](kb:check/dos-chosen-options-recorded-hklm-software-domain-os) | FAIL |
| Domain OS | [Signed-in user registry not found](kb:check/dos-signed-in-user-registry) | WARN |
