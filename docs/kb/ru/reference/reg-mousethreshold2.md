---
id: "reg-mousethreshold2"
title: "MouseThreshold2 (Mouse)"
section: "reference"
area: "gaming"
order: 130
summary: "Ускорение указателя выключено («Повышенная точность установки указателя»): курсор проходит одинаковое расстояние при одинаковом движении руки."
sources: ["playbook/Configuration/Tasks/gaming.yml:37", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `MouseThreshold2` в ключе `HKCU\Control Panel\Mouse`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_SZ) | всегда | все | [gaming.yml:37](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L37) |

## Зачем

Ускорение указателя выключено («Повышенная точность установки указателя»): курсор проходит одинаковое расстояние при одинаковом движении руки.

Раздел файла: Запись и Game Bar выключены (с 1.6.8); игровой режим остаётся включённым.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 37. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
