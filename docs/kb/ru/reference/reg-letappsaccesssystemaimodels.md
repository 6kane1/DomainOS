---
id: "reg-letappsaccesssystemaimodels"
title: "LetAppsAccessSystemAIModels (AppPrivacy)"
section: "reference"
area: "privacy"
order: 700
summary: "ИИ и Copilot убраны полностью (с 2.5.16)."
sources: ["playbook/Configuration/Tasks/privacy.yml:124", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `LetAppsAccessSystemAIModels` в ключе `HKLM\SOFTWARE\Policies\Microsoft\Windows\AppPrivacy`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `2` (REG_DWORD) | всегда | все | [privacy.yml:124](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/privacy.yml#L124) |

## Зачем

ИИ и Copilot убраны полностью (с 2.5.16). Приложения удаляются отдельно, служба ИИ тоже отключена. Здесь документированные политики, работающие на Pro: Recall как компонент (Windows удаляет его файлы; он есть только на ПК Copilot+), модели ИИ Windows для всех программ, кнопки ИИ в Paint и Блокноте, старая панель Copilot и её кнопка на панели задач.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает значение. Расхождение = FAIL; сразу после установки оно останавливает установку.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/privacy.yml` (Privacy and advertising), строка 124. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
