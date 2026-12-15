---
id: "svc-wsaifabricsvc"
title: "Служба WSAIFabricSvc"
section: "reference"
area: "services"
order: 300
summary: "Хост компонентов ИИ Windows (Click to Do, действия ИИ; замечен работающим на ПК без NPU) и сборщик инвентаризации, стоящий за оценщиком совместимости (его задачи и политика уже выключены, а служба всё равно работала)."
sources: ["playbook/Configuration/Tasks/services-extended.yml:18", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Служба Windows `WSAIFabricSvc` (ключ `HKLM\SYSTEM\CurrentControlSet\Services\WSAIFabricSvc`, значение `Start`).

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| тип запуска 4 (отключена) | всегда | все | [services-extended.yml:18](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services-extended.yml#L18) |

## Зачем

Хост компонентов ИИ Windows (Click to Do, действия ИИ; замечен работающим на ПК без NPU) и сборщик инвентаризации, стоящий за оценщиком совместимости (его задачи и политика уже выключены, а служба всё равно работала). Перестают работать: действия ИИ в Click to Do и «Фотографиях». Служба телеметрии DiagTrack описана в разделе конфиденциальности.

Раздел файла: Службы отчётов об ошибках и телеметрии.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает тип запуска (и работает ли служба, если плейбук её останавливает). Расхождение = FAIL; сразу после установки оно останавливает установку. Если службы или задачи нет в этой сборке Windows, результат SKIP.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/services-extended.yml` (More services off), строка 18. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
