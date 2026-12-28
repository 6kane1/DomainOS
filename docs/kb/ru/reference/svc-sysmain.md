---
id: "svc-sysmain"
title: "Служба SysMain"
section: "reference"
area: "services"
order: 320
summary: "SysMain остаётся включённой в любом случае: на ней держатся сжатие памяти и предварительная выборка."
sources: ["playbook/Configuration/Tasks/services-extended.yml:34", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Служба Windows `SysMain` (ключ `HKLM\SYSTEM\CurrentControlSet\Services\SysMain`, значение `Start`).

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| тип запуска 2 (автоматически) | всегда | все | [services-extended.yml:34](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services-extended.yml#L34) |

## Зачем

SysMain остаётся включённой в любом случае: на ней держатся сжатие памяти и предварительная выборка. Если её выключила ранняя тестовая сборка или другой твик, здесь она снова ставится на автоматический запуск и с 2.6.1 сразу запускается.

Раздел файла: Службы отчётов об ошибках и телеметрии.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает тип запуска (и работает ли служба, если плейбук её останавливает). Расхождение = FAIL; сразу после установки оно останавливает установку. Если службы или задачи нет в этой сборке Windows, результат SKIP.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/services-extended.yml` (More services off), строка 34. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
