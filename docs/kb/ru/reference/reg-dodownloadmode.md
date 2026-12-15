---
id: "reg-dodownloadmode"
title: "DODownloadMode (DeliveryOptimization)"
section: "reference"
area: "updates"
order: 80
summary: "Оптимизация доставки скачивает только с серверов Microsoft (только HTTP, DODownloadMode = 0, с 2.5.7)."
sources: ["playbook/Configuration/Tasks/updates.yml:25", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `DODownloadMode` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [updates.yml:25](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/updates.yml#L25) |

## Зачем

Оптимизация доставки скачивает только с серверов Microsoft (только HTTP, DODownloadMode = 0, с 2.5.7). ПК больше не раздаёт части обновлений и приложений другим ПК и не держит для этого кэш (нет входящего порта 7680). Центр обновления, Store, Xbox / Game Pass и Defender скачивают как раньше, только напрямую.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/updates.yml` (Windows Update), строка 25. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
