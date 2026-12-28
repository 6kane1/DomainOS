---
id: "health-system-files-sfc-verifyonly"
title: "Проверка системных файлов нашла проблему"
section: "check"
area: "windows-health"
order: 790
summary: "Только в полной проверке."
sources: ["playbook/Executables/Check-DomainOS.ps1:1064", "playbook/Executables/Check-DomainOS.ps1:1081", "playbook/Executables/Check-DomainOS.ps1:1082", "playbook/Executables/Check-DomainOS.ps1:1083"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN/FAIL  
**Строка отчёта:** `System files (sfc /verifyonly)`

## Что это значит

Только в полной проверке. sfc /verifyonly проверяет системные файлы, не исправляя их; результат берётся из его вывода и из строк [SR] этого запуска в %WINDIR%\Logs\CBS\CBS.log. FAIL: найдены нарушения целостности. WARN: нет ответа 30 минут, sfc не смог запуститься (ему нужна служба «Установщик модулей Windows») или результат не распознан.

## Что делать

FAIL: Выполните от администратора: DISM /Online /Cleanup-Image /RestoreHealth, затем перезагрузка и «Проверка» в Domain OS Setup. WARN (не запустился): служба «Установщик модулей Windows» (TrustedInstaller) должна иметь возможность запуститься (тип запуска «Вручную»). WARN (нет ответа / не распознано): смотрите %WINDIR%\Logs\CBS\CBS.log и запустите полную проверку снова.

## Ожидается

`no integrity violations`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1064, 1081, 1082, 1083. Страница создана скриптом `tools/gen-kb.py`.
