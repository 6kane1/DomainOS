---
id: "reg-ceipenable"
title: "CEIPEnable (Windows)"
section: "reference"
area: "privacy"
order: 90
summary: "Политики для программы улучшения качества ПО (CEIP), средства записи действий, отчётов об ошибках Windows и отчётов о заражениях от средства удаления вредоносных программ (MRT)."
sources: ["playbook/Configuration/Tasks/privacy.yml:28", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `CEIPEnable` в ключе `HKLM\SOFTWARE\Policies\Microsoft\SQMClient\Windows`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:28](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L28) |

## Зачем

Политики для программы улучшения качества ПО (CEIP), средства записи действий, отчётов об ошибках Windows и отчётов о заражениях от средства удаления вредоносных программ (MRT). Сама служба отчётов об ошибках выключается отдельно (раздел служб).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 28. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
