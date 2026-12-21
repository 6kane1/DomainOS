---
id: "svc-dmwappushservice"
title: "Служба dmwappushservice"
section: "reference"
area: "privacy"
order: 30
summary: "Служба телеметрии (DiagTrack) и её помощник для push-сообщений (dmwappushservice) выполняют фоновую работу и отправку данных, бесполезные для владельца ПК."
sources: ["playbook/Configuration/Tasks/privacy.yml:12", "playbook/Configuration/Tasks/privacy.yml:13", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Служба Windows `dmwappushservice` (ключ `HKLM\SYSTEM\CurrentControlSet\Services\dmwappushservice`, значение `Start`).

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| тип запуска 4 (отключена) | всегда | все | [privacy.yml:12](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L12) |
| остановить | всегда | все | [privacy.yml:13](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L13) |

## Зачем

Служба телеметрии (DiagTrack) и её помощник для push-сообщений (dmwappushservice) выполняют фоновую работу и отправку данных, бесполезные для владельца ПК. Каждая сначала отключается, затем останавливается (с 2.5.6). Новый тип запуска действует со следующего запуска Windows, поэтому до перезагрузки триггер ещё может запустить службу; проверка тогда предупреждает, а не сообщает о сбое.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает тип запуска (и работает ли служба, если плейбук её останавливает). Расхождение = FAIL; сразу после установки оно останавливает установку. Если службы или задачи нет в этой сборке Windows, результат SKIP. Служба, которая уже отключена, но ещё работает (её запустил триггер во время установки), = WARN: она остановится после перезагрузки.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 12. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
