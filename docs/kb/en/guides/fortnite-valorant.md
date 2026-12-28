---
id: fortnite-valorant
title: Fortnite and VALORANT in Toolbox 2.0.2
section: guides
order: 60
summary: How the Toolbox core mask for games under Easy Anti-Cheat and Vanguard works, what the author's recordings showed and what was not measured.
sources: [https://domainos.dev/guide-fortnite-valorant.html]
---
## What it is

Since version 2.0.2 Toolbox can set a core mask for games under Easy Anti-Cheat (Fortnite, Apex Legends, Rust, Elden Ring, Fall Guys, The Finals) and VALORANT. It is off by default and is turned on in [Game profile](kb:toolbox/game-profile) with a confirmation. Neither Epic nor Riot approved this: the account can be banned, with Vanguard also the PC.

## How it works

- Toolbox does not read the game's memory.
- It takes the game's running time from Windows' process list without opening the process.
- It sets the mask at most once a minute.
- If the anti-cheat refuses, Toolbox does not repeat it.
- Threads without a name are left alone: without reading memory they cannot be told apart from the anti-cheat's own threads.

## What the author's recordings showed

| Game | On the removed core | FPS | 1% low | Longest frame | Stutters |
|---|---|---|---|---|---|
| Fortnite | 0.0% of switches | 699 | not given | 4.3 ms | 16 small, all shorter than one 240 Hz refresh |
| VALORANT | 0.0% | 846 | 620 | 3.1 ms | 3 |

In Fortnite there were 2 waits over 0.1 ms out of 1.1 million, both in a background thread. In VALORANT the priorities Toolbox tried to set were not applied, so VALORANT keeps the mask only.

## What was not measured

Whether the mask makes the game smoother was not measured: that needs recordings without the mask in the same conditions. The rules of a fair comparison are in [Measure it yourself](kb:guides/measure-yourself).
