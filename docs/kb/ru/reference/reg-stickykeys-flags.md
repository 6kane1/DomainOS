---
id: "reg-stickykeys-flags"
title: "Flags (StickyKeys)"
section: "reference"
area: "gaming"
order: 140
summary: "Сочетания залипания, фильтрации и озвучивания клавиш (пять нажатий Shift, удержание Shift) больше не выбрасывают окно поверх игры."
sources: ["playbook/Configuration/Tasks/gaming.yml:40", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `Flags` в ключе `HKCU\Control Panel\Accessibility\StickyKeys`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `506` (REG_SZ) | всегда | все | [gaming.yml:40](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L40) |

## Зачем

Сочетания залипания, фильтрации и озвучивания клавиш (пять нажатий Shift, удержание Shift) больше не выбрасывают окно поверх игры.

Раздел файла: Запись и Game Bar выключены (с 1.6.8); игровой режим остаётся включённым.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 40. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
