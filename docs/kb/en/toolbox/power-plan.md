---
id: power-plan
title: Power plan
section: toolbox
area: system
order: 17
summary: Lists the Windows power plans and makes the chosen one active.
sources: [toolbox/app/src/pages/power_page.cpp, toolbox/core/src/ffi/pages/hw.rs]
---
## What it does

Opens a page with the power plans of this PC (read with `powercfg /list`), each with a short note, and **Use this plan** makes one active. Only the choice of the plan: core parking, boost mode and other hidden parameters are not edited, because on current processors changing them by hand gives no repeatable gain and often costs boost frequency.

Notes the page shows: Balanced is the plan AMD and Intel tune their current processors for and is recommended unless you measured otherwise; High performance keeps cores awake, with more power and heat at idle and usually a gain within noise on current processors; Ultimate Performance has no advantage over High performance in games; Power saver is not for games.

## What it writes

`powercfg /setactive <GUID>`: the active power scheme of Windows. No backup is made; the action goes to the [Action journal](kb:toolbox/action-journal).

## How to put it back

Choose the previous plan on the same page (or in Windows power settings). Factory reset and [Put everything back](kb:toolbox/put-everything-back) do not change the power plan.

## When you do not need it

When Balanced or the Domain OS plan (Balanced without USB and PCIe power saving) is active: both suit current processors.
