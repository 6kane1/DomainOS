---
id: "reg-userduckingpreference"
title: "UserDuckingPreference (Audio)"
section: "reference"
area: "gaming"
order: 100
summary: "Связь: Windows приглушает все остальные звуки на 80%, когда Discord, TeamSpeak или звонок открывают голосовой поток (Звук > Другие параметры звука > Связь)."
sources: ["playbook/Configuration/Tasks/gaming.yml:32", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `UserDuckingPreference` в ключе `HKCU\Software\Microsoft\Multimedia\Audio`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `3` (REG_DWORD) | всегда | все | [gaming.yml:32](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L32) |

## Зачем

Связь: Windows приглушает все остальные звуки на 80%, когда Discord, TeamSpeak или звонок открывают голосовой поток (Звук > Другие параметры звука > Связь). Задано «Действие не требуется»: игра сохраняет громкость.

Раздел файла: Запись и Game Bar выключены (с 1.6.8); игровой режим остаётся включённым.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 32. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
