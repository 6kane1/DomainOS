---
id: "svc-pcasvc"
title: "Служба PcaSvc"
section: "reference"
area: "services"
order: 280
summary: "Отчёты об ошибках Windows и помощник по совместимости программ."
sources: ["playbook/Configuration/Tasks/services-extended.yml:9", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Служба Windows `PcaSvc` (ключ `HKLM\SYSTEM\CurrentControlSet\Services\PcaSvc`, значение `Start`).

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| тип запуска 4 (отключена) | всегда | все | [services-extended.yml:9](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services-extended.yml#L9) |

## Зачем

Отчёты об ошибках Windows и помощник по совместимости программ. Перестают работать: отчёты о сбоях и окна «эта программа, возможно, установлена неправильно».

Раздел файла: Службы отчётов об ошибках и телеметрии.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает тип запуска (и работает ли служба, если плейбук её останавливает). Расхождение = FAIL; сразу после установки оно останавливает установку. Если службы или задачи нет в этой сборке Windows, результат SKIP.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/services-extended.yml` (More services off), строка 9. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
