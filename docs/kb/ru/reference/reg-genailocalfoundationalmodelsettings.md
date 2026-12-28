---
id: "reg-genailocalfoundationalmodelsettings"
title: "GenAILocalFoundationalModelSettings (Edge)"
section: "reference"
area: "privacy"
order: 390
summary: "ИИ в Edge (с 2.5.16): нет Copilot на новой вкладке, локальная модель ИИ не скачивается, сайты не получают доступ к встроенному ИИ, нет ИИ-поиска в истории и ИИ-тем."
sources: ["playbook/Configuration/Tasks/privacy.yml:70", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `GenAILocalFoundationalModelSettings` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Edge`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `1` (REG_DWORD) | всегда | все | [privacy.yml:70](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L70) |

## Зачем

ИИ в Edge (с 2.5.16): нет Copilot на новой вкладке, локальная модель ИИ не скачивается, сайты не получают доступ к встроенному ИИ, нет ИИ-поиска в истории и ИИ-тем. Боковая панель с Copilot уже выключена (HubsSidebarEnabled).

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 70. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
