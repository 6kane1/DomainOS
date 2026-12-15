---
id: "reg-backgroundmodeenabled"
title: "BackgroundModeEnabled (Edge)"
section: "reference"
area: "services"
order: 70
summary: "Edge остаётся установленным, но больше не держит процессы запущенными после закрытия окна."
sources: ["playbook/Configuration/Tasks/services.yml:17", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `BackgroundModeEnabled` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Edge`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | `svc-basic` | все | [services.yml:17](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services.yml#L17) |

## Зачем

Edge остаётся установленным, но больше не держит процессы запущенными после закрытия окна.

Раздел файла: Базовый набор (опция svc-basic, включена по умолчанию).

## Опция

Опция `svc-basic` «Unused jobs off, Edge does not stay in the background» (Лишние фоновые задачи) в AME Wizard (включена по умолчанию). Выключает задачи сбора данных и лишние фоновые службы, Edge больше не работает в фоне после закрытия. SysMain и всё нужное для игр остаётся.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/services.yml` (Services and background work), строка 17. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
