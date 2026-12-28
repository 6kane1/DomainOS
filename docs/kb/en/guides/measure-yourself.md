---
id: measure-yourself
title: Measure it yourself
section: guides
order: 80
summary: How to record a fair A/B comparison with WPR and DomainSchedTest, and how to read the result.
sources: [https://domainos.dev/measure.html, DomainSchedTest/kit/README.txt, https://domainos.dev/guide-thread-waits.html]
---
## Rules for a fair comparison

- The same PC, the same drivers and game settings. Change one thing, the one you compare.
- The same number of runs for each variant, for example 3 and 3 (5 and 5 is better). Compare the means and the ranges: when the ranges overlap, the difference is noise.
- The same scene every time, for example a deathmatch with bots on one map. Live play is noisy, so look at the ranges, not at one number.
- Alternate the variants when you can (A, B, A, B) so that time and heat do not favour one of them.
- In deathmatch, count your deaths: each death and respawn adds a pair of long frames, and a few deaths in a short run move the 0.1% low more than most settings. See [Visible CS2 hitches in deathmatch](kb:research/cs2-death-respawn-hitches).
- Idle measurements: 10 to 15 minutes after boot, everything closed, do not touch the PC.
- Compare numbers of one tool only. Tools compute 1% low differently, see [1% low and 0.1% low FPS](kb:guides/1-percent-low).

## Record first, analyse after

Record with Windows Performance Recorder (`wpr.exe`, part of Windows) into an `.etl` file, then let DomainSchedTest read the file. Do not compare live measurements: a WPR file can be read again, checked in another tool and compared with the same code.

DomainSchedTest is provided by the owner during tuning sessions; there is no public download. Its kit holds the WPR profiles:

| Profile | What it records |
|---|---|
| `DomainOS-Scheduler-Frames.wprp` | context switches, ReadyThread, DPCs, interrupts, DirectX frames |
| `DomainOS-Smoothness.wprp` | the same scheduler events plus the providers PresentMon needs for CPU and GPU busy time per frame |
| `DomainOS-Anatomy.wprp` | scheduler events plus CPU samples, to see which modules a thread runs in |

## The commands

In an administrator terminal, in the folder the kit was unpacked to (`C:\SchedTest`). Go to the same place in the game every time, paste the line and switch back to the game at once; the recording starts after 10 s and runs 35 s:

```
Start-Sleep 10; wpr -start .\DomainOS-Scheduler-Frames.wprp -filemode; Start-Sleep 35; wpr -stop .\base1.etl
```

Make the report (for another game replace `cs2`; `240` is the refresh rate of your monitor):

```
.\DomainSchedTest.exe --etl .\base1.etl --mode game --process cs2 --hz 240 --label "base" --out C:\SchedTest\results --yes
```

The first 5 seconds of the recording are not counted. Repeat for `base2.etl` and `base3.etl` with the label `base`, change one setting, record three more with the label `test`, and compare the means of three.

If WPR says a recording is already running: `wpr -cancel` (it stops any other WPR recording too).

The recorder window `DomainSchedRec.exe` in the same kit does the same with a hotkey (Ctrl + Alt + F10 by default): choose the mode "WPR + .etl" so the `.etl` file is kept.

## Smoothness while alive (CS2)

DomainSchedTest can count only the frames while you are alive, using the game's own Game State Integration:

```
.\DomainSchedTest.exe --gsi-config
Start-Process .\DomainSchedTest.exe -ArgumentList '--gsi-listen','--out',"$pwd\gsi.log"
Start-Sleep 10; wpr -start .\DomainOS-Smoothness.wprp -filemode; Start-Sleep 60; wpr -stop .\A1.etl
.\DomainSchedTest.exe --smooth --etl .\A1.etl --label A --out C:\SchedTest\smooth
```

The first line once (then restart CS2; to remove it, delete `gamestate_integration_domainos_schedtest.cfg` from the CS2 folder), the second once per series, the last two per run. With two labels the program prints a comparison over the same number of runs per label.

## Reading the result

- Means and ranges of average FPS, 1% low and 0.1% low per variant. Overlapping ranges mean no proven difference.
- Thread waits: p99.9 of the game's waits and waits over 20 us per second. Short waits with stutters still present point to the GPU or the game, not Windows.
- Frames are measured at the game's present calls, not at the display; lows by present are a little more pessimistic than what the screen shows.

## Privacy

Do not post the `.etl` file: it shows the names of your programs. Only the results folder is needed for a report.
