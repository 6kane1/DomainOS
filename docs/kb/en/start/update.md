---
id: update
title: Update and change options
section: start
order: 50
summary: A newer Domain OS is applied with AME Wizard over the installed one; Toolbox's update card can download it; applying again with other ticks changes the options.
sources: [README.md, toolbox/core/src/system/updater.rs]
---
## A newer Domain OS

Download the newer `Domain-OS-<version>.apbx` and apply it with AME Wizard **over** the installed version, without undoing first: the original state is kept, and whatever the newer version touches in addition is added to it, so one Undo still returns everything.

Toolbox checks the signed update list of Domain OS. When a newer playbook is out it shows an update card that downloads the `.apbx`, checks its size and SHA-256 against the signed list and shows the file; AME Wizard installs it. Toolbox itself updates the same way, from the same signed list.

## What an update puts back

Settings of an earlier version that the new one no longer makes, and everything an option had changed that you ticked last time and not now: services (file indexing, printing, file sharing and the others), the 26H2 hold, drivers from Windows Update, notifications, dark theme, the administrator prompt, hibernation, the power plan, the wallpapers, the taskbar pins, removed Windows components. A value you changed yourself since stays as you set it.

Not put back: removed apps and OneDrive (get them from the Store or microsoft.com), the runtimes and Toolbox (they stay installed). Something Windows refused is named in `install.log` (`NOT PUT BACK`) and tried again by the next install and by Undo.

## Change options

Apply the playbook again with AME Wizard and tick the options you want now. Unticking an option puts back what it changed (removed apps excepted). The options of the last install are recorded in `HKLM\SOFTWARE\Domain OS\Options`.

To give Windows Update back its defaults, run Start > Domain OS > **"Give Windows Update back its defaults"**.

## After a Windows update

If a Windows update changed a setting of the playbook, Check Domain OS shows it and applying the playbook again puts it right. The five Cross Device Resume values are written again at every start by the task `\Domain OS\Keep after updates`.

## The 26H2 hold ends

26H2 gets security updates until October 2028. Before then, apply a newer Domain OS (it moves the hold) or run "Give Windows Update back its defaults". From April 2028 the check warns about it.

Domain OS Setup, our own installer, is in testing; it is not part of 2.5.1.
