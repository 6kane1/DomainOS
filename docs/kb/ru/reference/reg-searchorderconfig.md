---
id: "reg-searchorderconfig"
title: "SearchOrderConfig (DriverSearching)"
section: "reference"
area: "updates"
order: 50
summary: "Драйверы не приходят через Центр обновления: вы ставите драйверы производителей (см."
sources: ["playbook/Configuration/Tasks/updates.yml:16", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `SearchOrderConfig` в ключе `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | `updates-no-drivers` | все | [updates.yml:16](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/updates.yml#L16) |

## Зачем

Драйверы не приходят через Центр обновления: вы ставите драйверы производителей (см. инструкцию по драйверам: Domain OS Setup, раздел «Проверка», кнопка «Драйверы»).

## Опция

Опция `updates-no-drivers` «Без драйверов из Windows Update» в Domain OS Setup (включена по умолчанию). Windows Update перестаёт ставить и подменять драйверы. Драйверы видеокарты, чипсета и сети ставите с сайтов производителей. Инструкция: Domain OS Setup, вкладка «Проверка», кнопка «Драйверы».

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: снимите её в Domain OS Setup (раздел «Установка») и нажмите «Применить»; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/updates.yml` (Windows Update), строка 16. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
