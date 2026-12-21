---
id: "reg-wifisession-start"
title: "Start (WiFiSession)"
section: "reference"
area: "gaming"
order: 270
summary: "Сетевые сессии трассировки, которые Windows постоянно пишет в файлы (только для диагностики), не запускаются при загрузке."
sources: ["playbook/Configuration/Tasks/gaming.yml:100", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `Start` в ключе `HKLM\SYSTEM\CurrentControlSet\Control\WMI\Autologger\WiFiSession`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [gaming.yml:100](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L100) |

## Зачем

Сетевые сессии трассировки, которые Windows постоянно пишет в файлы (только для диагностики), не запускаются при загрузке. Журналы событий, сессии Defender и самого ядра не затрагиваются.

Раздел файла: Меньше фоновых прерываний (с 2.4.6; по документации Microsoft и открытым исследованиям).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 100. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
