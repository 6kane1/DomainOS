---
id: "reg-diagnosticdata"
title: "DiagnosticData (Edge)"
section: "reference"
area: "privacy"
order: 220
summary: "Microsoft Edge не отправляет необязательные диагностические данные (политика Edge DiagnosticData = 0, только обязательные)."
sources: ["playbook/Configuration/Tasks/privacy.yml:44", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `DiagnosticData` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Edge`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:44](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L44) |

## Зачем

Microsoft Edge не отправляет необязательные диагностические данные (политика Edge DiagnosticData = 0, только обязательные).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 44. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
