---
id: "scripts-hibernation-hibernateenabled"
title: "Гибернация не выключена"
section: "check"
area: "script-results"
order: 120
summary: "С опцией hibernate-off установка выключает гибернацию; проверка читает HibernateEnabled в HKLM\\SYSTEM\\CurrentControlSet\\Control\\Power и ждёт 0 (отсутствие значения тоже засчитывается)."
sources: ["playbook/Executables/Check-DomainOS.ps1:469"]
generated: true
---

**Область проверки:** Результаты скриптов  
**Статус:** FAIL  
**Строка отчёта:** `Hibernation (HibernateEnabled)`

## Что это значит

С опцией hibernate-off установка выключает гибернацию; проверка читает HibernateEnabled в HKLM\SYSTEM\CurrentControlSet\Control\Power и ждёт 0 (отсутствие значения тоже засчитывается). FAIL бывает в проверке в конце установки; позже то же самое показывается как INFO, потому что пользователь мог включить гибернацию сам.

## Что делать

Выполните от администратора: powercfg /hibernate off, либо установите Domain OS снова через Domain OS Setup.

## Ожидается

`0`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 469. Страница создана скриптом `tools/gen-kb.py`.
