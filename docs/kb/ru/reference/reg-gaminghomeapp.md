---
id: "reg-gaminghomeapp"
title: "GamingHomeApp (GamingConfiguration)"
section: "reference"
area: "gaming"
order: 70
summary: "Режим Xbox (Параметры > Игры > Режим Xbox, полноэкранная оболочка Xbox в 25H2 и новее) выключен: переключатель лишь очищает домашнее приложение учётной записи (проверено на ПК автора: «Microsoft.GamingApp_8wekyb3d8bbw..."
sources: ["playbook/Configuration/Tasks/gaming.yml:20", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `GamingHomeApp` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\GamingConfiguration`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| (empty) (REG_SZ) | всегда | все | [gaming.yml:20](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L20) |

## Зачем

Режим Xbox (Параметры > Игры > Режим Xbox, полноэкранная оболочка Xbox в 25H2 и новее) выключен: переключатель лишь очищает домашнее приложение учётной записи (проверено на ПК автора: «Microsoft.GamingApp_8wekyb3d8bbwe!Microsoft.Xbox.App» становится пустой строкой). Само приложение Xbox остаётся. Откат возвращает прежнее значение.

Раздел файла: Запись и Game Bar выключены (с 1.6.8); игровой режим остаётся включённым.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 20. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
