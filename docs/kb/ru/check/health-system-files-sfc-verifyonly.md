---
id: "health-system-files-sfc-verifyonly"
title: "Проверка системных файлов нашла проблему"
section: "check"
area: "windows-health"
order: 790
summary: "Только в полной проверке."
sources: ["playbook/Executables/Check-DomainOS.ps1:949", "playbook/Executables/Check-DomainOS.ps1:966", "playbook/Executables/Check-DomainOS.ps1:967", "playbook/Executables/Check-DomainOS.ps1:968"]
generated: true
---

**Область проверки:** Состояние Windows  
**Статус:** WARN/FAIL  
**Строка отчёта:** `System files (sfc /verifyonly)`

## Что это значит

Только в полной проверке. sfc /verifyonly проверяет системные файлы, не исправляя их; результат берётся из его вывода и из строк [SR] этого запуска в %WINDIR%\Logs\CBS\CBS.log. FAIL: найдены нарушения целостности. WARN: нет ответа 30 минут, sfc не смог запуститься (ему нужна служба «Установщик модулей Windows») или результат не распознан.

## Что делать

FAIL: Выполните от администратора: DISM /Online /Cleanup-Image /RestoreHealth, затем sfc /scannow, затем перезагрузка. WARN (не запустился): служба «Установщик модулей Windows» (TrustedInstaller) должна иметь возможность запуститься (тип запуска «Вручную»). WARN (нет ответа / не распознано): смотрите %WINDIR%\Logs\CBS\CBS.log и запустите полную проверку снова.

## Ожидается

`no integrity violations`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 949, 966, 967, 968. Страница создана скриптом `tools/gen-kb.py`.
