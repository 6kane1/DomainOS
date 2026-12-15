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

Драйверы не приходят через Центр обновления: вы ставите драйверы производителей (см. инструкцию по драйверам в Пуск > Domain OS > "First steps (drivers)").

## Опция

Опция `updates-no-drivers` «No drivers from Windows Update» (Без драйверов из Windows Update) в AME Wizard (включена по умолчанию). Windows Update перестаёт ставить и подменять драйверы. Драйверы видеокарты, чипсета и сети ставите с сайтов производителей. Инструкция: Пуск > Domain OS > First steps (drivers).

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/updates.yml` (Windows Update), строка 15. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
