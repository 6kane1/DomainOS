---
id: "reg-excludewudriversinqualityupdate"
title: "ExcludeWUDriversInQualityUpdate (WindowsUpdate)"
section: "reference"
area: "updates"
order: 40
summary: "Драйверы не приходят через Центр обновления: вы ставите драйверы производителей (см."
sources: ["playbook/Configuration/Tasks/updates.yml:15", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `ExcludeWUDriversInQualityUpdate` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | `updates-no-drivers` | все | [updates.yml:15](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/updates.yml#L15) |

## Зачем

Драйверы не приходят через Центр обновления: вы ставите драйверы производителей (см. инструкцию по драйверам: Domain OS Setup, раздел «Проверка», кнопка «Драйверы»).

## Опция

Опция `updates-no-drivers` «Без драйверов из Windows Update» в Domain OS Setup (включена по умолчанию). Windows Update перестаёт ставить и подменять драйверы. Драйверы видеокарты, чипсета и сети ставите с сайтов производителей. Инструкция: Domain OS Setup, вкладка «Проверка», кнопка «Драйверы».

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: снимите её в Domain OS Setup (раздел «Установка») и нажмите «Применить»; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/updates.yml` (Windows Update), строка 15. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
