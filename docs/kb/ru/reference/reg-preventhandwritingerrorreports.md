---
id: "reg-preventhandwritingerrorreports"
title: "PreventHandwritingErrorReports (HandwritingErrorReports)"
section: "reference"
area: "privacy"
order: 150
summary: "Ввод, рукописный ввод и речь: Windows не учится на том, что вы печатаете и пишете, онлайн-распознавание речи выключено, образцы почерка и отчёты об ошибках не отправляются."
sources: ["playbook/Configuration/Tasks/privacy.yml:36", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `PreventHandwritingErrorReports` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\HandwritingErrorReports`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [privacy.yml:36](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L36) |

## Зачем

Ввод, рукописный ввод и речь: Windows не учится на том, что вы печатаете и пишете, онлайн-распознавание речи выключено, образцы почерка и отчёты об ошибках не отправляются.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 36. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
