---
id: 1-percent-low
title: 1% low and 0.1% low FPS
section: guides
order: 20
summary: What 1% low and 0.1% low mean, how different tools compute them and how to compare two setups fairly.
sources: [https://domainos.dev/guide-1-percent-low.html]
---
## Why the average misleads

Average FPS tells how many frames come out per second on average. It does not tell how evenly they come. You can have 700 FPS on average and visible stutters.

**1% low** shows the slowest frames: the frame rate you would get if every frame were as slow as the worst 1%. **0.1% low** is the same for the worst thousandth of frames, the rarest and most visible stutters. The closer the 1% and 0.1% low are to the average, the smoother the game.

## Tools compute it differently

- **Percentile:** take the frame time that only 1% of frames exceed and turn it into FPS (1000 / time in ms). DomainSchedTest does this.
- **Mean of the worst:** take every frame in the worst 1% and average them. CapFrameX does this in its "1% Low".

Never compare numbers from different tools: the same recording gives different values. Compare runs of one tool, computed one way.

## How to compare two setups fairly

- Change one thing: the one you compare. Same PC, drivers and game settings.
- The same number of runs for each setup, for example 3 and 3. One number proves nothing: live play is noisy.
- Look at the ranges. If the ranges of two setups overlap, the difference is noise.

An example of how little the average says, from the developer's PC (Dust2 benchmark, CapFrameX, 2 runs each): the 1% low was 271 without Toolbox and 286 with a 1.16.0 test build, the average FPS 700 and 715. Two runs each do not prove a gain, and Toolbox 1.x worked differently from the current 2.x.

## What to measure with

DomainSchedTest, the project's benchmark tool, makes several runs in a row and one table with means and ranges. It is provided by the owner during tuning sessions; the rules are in [Measure it yourself](kb:guides/measure-yourself).
