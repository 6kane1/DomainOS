---
id: scheduler-tweaks-measured
title: "Scheduler, DPC, timer and MMCSS tweaks: code and measurements"
section: research
order: 90
summary: Which popular scheduler, DPC, timer, MMCSS and power values Windows actually reads, and which of them changed CS2 frames when measured.
sources: ["research notes PLANIROVSHCHIK-status-2026-12-12.txt (not published)", "research notes windows-scheduler.md (not published)", "research notes kernel-knobs-scheduler-dpc-timer.md (not published)", "author's measurement notes (not published)"]
---
## Question

Tweak lists change many kernel, timer, MMCSS and power values for games. Which of them does Windows read at all, and which change CS2 frames when measured?

## Method

- The kernel and mmcss.sys of Windows 11 build 26300.10248 were read in Ghidra and IDA with Microsoft public symbols.
- Values that the code really uses were measured in CS2 on one PC (Ryzen 7 7800X3D, RTX 5060), A/B with DomainSchedTest, between 19.11 and 12.12.2026.
- Labels: measured (result on this PC), placebo (not read or no effect by the code), harmful (makes things worse by the code), works but not measured.

## Numbers

Measured on this PC:

| Value | Result |
|---|---|
| Win32PrioritySeparation 0x26 vs 0x18 | no difference in frames (19.11). By the code a difference only appears with background load on the same cores |
| DynamicHeteroCpuPolicyImportantPriority 9 + HeteroSchedulerOptionsMask 4 + HeteroSchedulerOptions 0 | no difference: 821 FPS vs 798 to 840 |
| LongDpcRuntimeThreshold 50, LongDpcQueueThreshold 2 | waits behind the GPU driver DPC 40 to 240 per run became 0 to 3, but game threads gained nothing, frames within the spread; removed from the playbook in 2.5.6 |
| Game mask without CPU 0 | 5 to 10 times more queuing between game threads |
| EPP 0 | worse |
| Idle disabled (IDLEDISABLE 1) | game thread wait p99 1.9 us instead of 3.2, but FPS minus 10% and 1% low minus 15% |
| Shallow idle thresholds | no difference |
| C1 only (IDLESTATEMAX 1) | no difference, p99 wait 3.3 us with and without |

By the code:

| Value | Status |
|---|---|
| Quantum | 1/18 of a tick, always on: in focus 31.25 ms, visible 15.6 ms, minimized and background 1.74 ms |
| Foreground boost | lasts all the time the game is in focus, not only after waits |
| ForceForegroundBoostDecay | harmful: the game loses the foreground boost |
| ThreadDpcEnable 0 | harmful: threaded DPCs become uninterruptible over the game's threads |
| DpcQueueDepth, MinimumDpcRate, IdealDpcRate, AdjustDpcThreshold | placebo, the kernel adjusts them every tick |
| Timer resolution | does not change the quantum length; CS2 already requests 1 ms itself |
| GlobalTimerResolutionRequests 1 | placebo for CS2, it requests the resolution itself |
| SerializeTimerExpiration 1 | placebo, already the default |
| DisableLowQosTimerResolution | placebo for the game in focus |
| EnablePerCpuClockTickScheduling, SkipTickOverride | harmful to change: the default per-CPU tick gives the fewest interrupts on game cores |
| CacheAwareScheduling bit 0x10 | harmful: empties the process working set on a CPU set change |
| MMCSS Games task (Priority, Scheduling Category, GPU Priority) | placebo for CS2: the game makes no avrt calls |
| GPU Priority, SFIO Priority | placebo for every program: the strings are not in mmcss.sys, avrt.dll, dxgkrnl.sys or the kernel |
| Clock Rate, Background Only, Latency Sensitive | placebo, read only for a debug log |
| SystemResponsiveness 0 | placebo, Windows turns 0 into 20; the real minimum is 10; 100 switches MMCSS off |
| NoLazyMode 1 | harmful: MMCSS threads lose priority more often |
| NetworkThrottlingIndex 0xFFFFFFFF | works only while an MMCSS thread exists (mostly while audio plays); not measured |
| SCHEDPOLICY 2 | placebo for the game; Automatic already gives the two long game threads the best cores |

## Verdict

- None of the values measured on this PC gave more frames. The DPC thresholds unload the system, not the game.
- Most of the popular values in the second table are placebo by the code, and six are harmful.
- What works but was not measured (starvation boost settings, CacheAwareScheduling 0x27, SerializeTimerExpiration 2) only matters when all cores are busy: six cores or fewer and a heavy background.

## Limits

- Code read on build 26300.10248; other builds can differ.
- Measurements on one PC with 8 cores and one L3. Hybrid Intel and two-die Ryzen CPUs use code paths that this PC does not take.
