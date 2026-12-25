---
id: "tweaks-processor-security-workarounds-featuresettingsov"
title: "Защита от Spectre / Meltdown выключена"
section: "check"
area: "third-party-tweaks"
order: 620
summary: "FeatureSettingsOverride и FeatureSettingsOverrideMask в HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management заданы оба и выключают защиту от Spectre / Meltdown (биты 1 или 2 в обоих, KB4073119)."
sources: ["playbook/Executables/Check-DomainOS.ps1:847"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `Processor security workarounds (FeatureSettingsOverride)`

## Что это значит

FeatureSettingsOverride и FeatureSettingsOverrideMask в HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management заданы оба и выключают защиту от Spectre / Meltdown (биты 1 или 2 в обоих, KB4073119). На современных процессорах это почти ничего не даёт, а античит может это не принять. Сам Domain OS это значение не задаёт: его записала другая программа или старый твик.

## Что делать

Защиту от Spectre / Meltdown выключила другая программа. Вернуть значение Windows по умолчанию: reg delete "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" /v FeatureSettingsOverride /f и то же для FeatureSettingsOverrideMask, затем перезагрузка

## Ожидается

`the Windows default`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 847. Страница создана скриптом `tools/gen-kb.py`.
