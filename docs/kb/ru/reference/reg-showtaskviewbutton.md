---
id: "reg-showtaskviewbutton"
title: "ShowTaskViewButton (Advanced)"
section: "reference"
area: "interface"
order: 40
summary: "Панель задач."
sources: ["playbook/Configuration/Tasks/interface.yml:13", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Значение реестра `ShowTaskViewButton` в ключе `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| `0` (REG_DWORD) | `taskbar-clean` | все | [interface.yml:13](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/interface.yml#L13) |

## Зачем

Панель задач. С опцией «Чистая панель задач» (включена по умолчанию) остаётся только кнопка Пуск: нет поиска, представления задач и кнопки чата, все закреплённые программы откреплены (Set-Taskbar.ps1). Без этой опции поиск становится значком.

## Опция

Опция `taskbar-clean` «Clean taskbar: only the Start button, no pins» (Чистая панель задач) в AME Wizard (включена по умолчанию). Убирает с панели задач поиск, виджеты, представление задач и закреплённые значки. Закрепить своё можно как обычно.

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает значение. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/interface.yml` (Interface), строка 13. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
