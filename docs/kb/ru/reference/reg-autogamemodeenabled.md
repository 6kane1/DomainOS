---
id: "reg-autogamemodeenabled"
title: "AutoGameModeEnabled (GameBar)"
section: "reference"
area: "gaming"
order: 80
summary: "Игровой режим остаётся включённым, как в Windows: драйвер AMD 3D V-Cache на Ryzen X3D с двумя CCD использует его, чтобы держать игры на CCD с V-Cache, а ещё он не даёт Центру обновления ставить драйверы и просить пере..."
sources: ["playbook/Configuration/Tasks/gaming.yml:27", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `AutoGameModeEnabled` в ключе `HKCU\Software\Microsoft\GameBar`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [gaming.yml:27](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/gaming.yml#L27) |

## Зачем

Игровой режим остаётся включённым, как в Windows: драйвер AMD 3D V-Cache на Ryzen X3D с двумя CCD использует его, чтобы держать игры на CCD с V-Cache, а ещё он не даёт Центру обновления ставить драйверы и просить перезагрузку во время игры. Значение пишется явно, чтобы режим был включён, даже если вы или другая программа выключили его раньше (по умолчанию в Windows он тоже включён). Версии 1.5.x выключали его; установка возвращает. Откат возвращает прежние значения.

Раздел файла: Запись и Game Bar выключены (с 1.6.8); игровой режим остаётся включённым.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/gaming.yml` (Gaming settings), строка 27. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
