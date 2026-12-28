---
id: "reg-disabletailoredexperienceswithdiagnosticdata"
title: "DisableTailoredExperiencesWithDiagnosticData (CloudContent)"
section: "reference"
area: "privacy"
order: 590
summary: "То же политикой (с 2.5.16, работает на Pro), и без предложений сторонних издателей."
sources: ["playbook/Configuration/Tasks/privacy.yml:102", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `DisableTailoredExperiencesWithDiagnosticData` в ключе `HKCU\SOFTWARE\Policies\Microsoft\Windows\CloudContent`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [privacy.yml:102](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L102) |

## Зачем

То же политикой (с 2.5.16, работает на Pro), и без предложений сторонних издателей.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 102. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
