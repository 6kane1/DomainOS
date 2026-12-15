---
id: "reg-diagtrack-listener-start"
title: "Start (Diagtrack-Listener)"
section: "reference"
area: "privacy"
order: 40
summary: "Сессия трассировки службы телеметрии (autologger Diagtrack-Listener) больше не запускается при загрузке: сама DiagTrack отключена, и сессия собирала бы впустую (с 2.5.7)."
sources: ["playbook/Configuration/Tasks/privacy.yml:18", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `Start` в ключе `HKLM\SYSTEM\CurrentControlSet\Control\WMI\Autologger\Diagtrack-Listener`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | всегда | все | [privacy.yml:18](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L18) |

## Зачем

Сессия трассировки службы телеметрии (autologger Diagtrack-Listener) больше не запускается при загрузке: сама DiagTrack отключена, и сессия собирала бы впустую (с 2.5.7). Затрагиваются только сессии тех служб, которые Domain OS выключает сам. Некоторые сборки не дают писать в ключи autologger даже с наивысшими правами; отказ пишется в журнал, а проверка предупреждает, не останавливая установку.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = WARN, не FAIL: на некоторых сборках Windows не даёт записать это или переписывает его сама; установка не останавливается.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 18. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
