---
id: "reg-allownewsandinterests"
title: "AllowNewsAndInterests (Dsh)"
section: "reference"
area: "privacy"
order: 620
summary: "Панель виджетов (процесс ленты новостей) выключена."
sources: ["playbook/Configuration/Tasks/privacy.yml:124", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `AllowNewsAndInterests` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Dsh`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:124](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L124) |

## Зачем

Панель виджетов (процесс ленты новостей) выключена. На некоторых сборках 26H2 этот ключ заблокирован даже для наивысших прав: отказ пишется в журнал, установка продолжается, а проверка сообщает о расхождении только предупреждением.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Расхождение = WARN, не FAIL: на некоторых сборках Windows не даёт записать это или переписывает его сама; установка не останавливается.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 124. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
