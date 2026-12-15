---
id: "svc-printworkflowusersvc"
title: "Служба PrintWorkflowUserSvc"
section: "reference"
area: "services"
order: 120
summary: "Шаблон службы для каждого пользователя: Windows создаёт по копии на каждую вошедшую учётную запись (Имя_xxxxx), поэтому задаётся тип запуска шаблона; уже работающая копия завершается при перезагрузке."
sources: ["playbook/Configuration/Tasks/services.yml:53", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Служба Windows `PrintWorkflowUserSvc` (ключ `HKLM\SYSTEM\CurrentControlSet\Services\PrintWorkflowUserSvc`, значение `Start`).

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| тип запуска 4 (отключена) | `svc-no-printer` | все | [services.yml:53](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services.yml#L53) |

## Зачем

Шаблон службы для каждого пользователя: Windows создаёт по копии на каждую вошедшую учётную запись (Имя_xxxxx), поэтому задаётся тип запуска шаблона; уже работающая копия завершается при перезагрузке. Некоторые сборки не дают изменить тип запуска шаблона даже с наивысшими правами; проверка тогда предупреждает, не останавливая установку.

Раздел файла: Оборудование, которого нет на этом ПК (с 2.5.7; каждое пунктом опции, выключено по умолчанию).

## Опция

Опция `svc-no-printer` «No printer: printing and Print to PDF stop working» (Без принтера) в AME Wizard (выключена по умолчанию). Выключает диспетчер печати, PrintNotify и PrintWorkflowUserSvc. Не работает ни один принтер, ни «Microsoft Print to PDF»; некоторые программы ждут диспетчер печати при нажатии «Печать».

## Как проверяется

Проверка (Check Domain OS в Пуск > Domain OS и последний шаг установки) читает тип запуска (и работает ли служба, если плейбук её останавливает). Расхождение = WARN, не FAIL: на некоторых сборках Windows не даёт записать это или переписывает его сама; установка не останавливается. Если службы или задачи нет в этой сборке Windows, результат SKIP.

## Как вернуть

Undo Domain OS (Пуск > Domain OS) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением. Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/services.yml` (Services and background work), строка 53. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
