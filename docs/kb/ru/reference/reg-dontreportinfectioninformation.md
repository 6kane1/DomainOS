---
id: "reg-dontreportinfectioninformation"
title: "DontReportInfectionInformation (MRT)"
section: "reference"
area: "privacy"
order: 130
summary: "Политики для программы улучшения качества ПО (CEIP), средства записи действий, отчётов об ошибках Windows и отчётов о заражениях от средства удаления вредоносных программ (MRT)."
sources: ["playbook/Configuration/Tasks/privacy.yml:32", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `DontReportInfectionInformation` в ключе `HKLM\SOFTWARE\Policies\Microsoft\MRT`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [privacy.yml:32](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L32) |

## Зачем

Политики для программы улучшения качества ПО (CEIP), средства записи действий, отчётов об ошибках Windows и отчётов о заражениях от средства удаления вредоносных программ (MRT). Сама служба отчётов об ошибках выключается отдельно (раздел служб).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 32. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
