---
id: "reg-maintenancedisabled"
title: "MaintenanceDisabled (Maintenance)"
section: "reference"
area: "gaming"
order: 200
summary: "Каждая из этих настроек обычная: сохраняется вместе с остальными, откат её возвращает."
sources: ["playbook/Configuration/Tasks/gaming.yml:80", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `MaintenanceDisabled` в ключе `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Schedule\Maintenance`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [gaming.yml:80](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L80) |

## Зачем

Каждая из этих настроек обычная: сохраняется вместе с остальными, откат её возвращает. Ни одна не меняет безопасность. Автоматическое обслуживание выключено: Windows больше не запускает пачку задач простоя (оптимизация дисков, очистка, оценка совместимости), пока ПК ждёт, например в меню игры. Удалённые файлы на SSD по-прежнему сразу освобождаются NTFS (TRIM); «Оптимизацию дисков» и «Очистку диска» можно запустить вручную.

Раздел файла: Меньше фоновых прерываний (с 2.4.6; по документации Microsoft и открытым исследованиям).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 80. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
