---
id: "tweaks-clearpagefileatshutdown"
title: "Файл подкачки очищается при выключении"
section: "check"
area: "third-party-tweaks"
order: 690
summary: "ClearPageFileAtShutdown в HKLM\\SYSTEM\\CurrentControlSet\\Control\\Session Manager\\Memory Management не равен 0."
sources: ["playbook/Executables/Check-DomainOS.ps1:877"]
generated: true
---

**Область проверки:** Чужие твики  
**Статус:** WARN  
**Строка отчёта:** `ClearPageFileAtShutdown`

## Что это значит

ClearPageFileAtShutdown в HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management не равен 0. При каждом выключении файл подкачки заполняется нулями: медленное выключение и запись на SSD, для игр выигрыша нет.

## Что делать

Оставьте, только если вы включили это ради безопасности. Вернуть: reg add "HKLM\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" /v ClearPageFileAtShutdown /t REG_DWORD /d 0 /f

## Ожидается

`0 or missing`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 877. Страница создана скриптом `tools/gen-kb.py`.
