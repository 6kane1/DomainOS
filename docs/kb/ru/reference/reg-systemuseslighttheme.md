---
id: "reg-systemuseslighttheme"
title: "SystemUsesLightTheme (Personalize)"
section: "reference"
area: "interface"
order: 70
summary: "Тёмная тема для Windows и приложений (Параметры > Персонализация > Цвета)."
sources: ["playbook/Configuration/Tasks/interface.yml:18", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `SystemUsesLightTheme` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | `ui-dark` | все | [interface.yml:18](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/interface.yml#L18) |

## Зачем

Тёмная тема для Windows и приложений (Параметры > Персонализация > Цвета). Опция, включена по умолчанию.

## Опция

Опция `ui-dark` «Dark theme for Windows and apps» (Тёмная тема) в AME Wizard (включена по умолчанию). Тёмная тема для Windows и для приложений, которые её поддерживают.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/interface.yml` (Interface), строка 18. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
