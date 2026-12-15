---
id: "reg-usenexusforgamebarenabled"
title: "UseNexusForGameBarEnabled (GameBar)"
section: "reference"
area: "gaming"
order: 40
summary: "Game Bar не открывается по Win+G и кнопке Xbox на геймпаде, панель советов при запуске выключена."
sources: ["playbook/Configuration/Tasks/gaming.yml:14", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `UseNexusForGameBarEnabled` в ключе `HKCU\Software\Microsoft\GameBar`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [gaming.yml:14](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L14) |

## Зачем

Game Bar не открывается по Win+G и кнопке Xbox на геймпаде, панель советов при запуске выключена. Приложение остаётся установленным (вход в Xbox, Gaming Services и античиты от оверлея не зависят), его можно снова включить в Параметры > Игры > Game Bar.

Раздел файла: Запись и Game Bar выключены (с 1.6.8); игровой режим остаётся включённым.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 14. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
