---
id: "tweaks-enableprefetcher"
title: "Предзагрузка урезана"
section: "check"
area: "third-party-tweaks"
order: 670
summary: "EnablePrefetcher в HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management\\PrefetchParameters не равен 3."
sources: ["playbook/Executables/Check-DomainOS.ps1:872"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `EnablePrefetcher`

## Что это значит

EnablePrefetcher в HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters не равен 3. Предзагрузка урезана (бит 0 AppLaunch, бит 1 Activity), программы и игры запускаются медленнее. Сам Domain OS это значение не задаёт: его записала другая программа или старый твик.

## Что делать

Вернуть: reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management\PrefetchParameters" /v EnablePrefetcher /t REG_DWORD /d 3 /f

## Ожидается

`3 or missing`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 872. Страница создана скриптом `tools/gen-kb.py`.
