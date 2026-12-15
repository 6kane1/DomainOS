---
id: "run-install-runtimes"
title: "Скрипт Install-Runtimes.ps1"
section: "reference"
area: "tools"
order: 10
summary: "Каждый скрипт Domain OS завершается с кодом 0, если сделал работу или делать было нечего; любой другой код останавливает установку, а причина пишется в %ProgramData%\\Domain OS\\Logs."
sources: ["playbook/Configuration/Tasks/software.yml:8", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Install-Runtimes.ps1` (`playbook/Executables/Install-Runtimes.ps1`), аргументы: `нет`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | `install-runtimes` | все | [software.yml:8](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/software.yml#L8) |

## Зачем

Каждый скрипт Domain OS завершается с кодом 0, если сделал работу или делать было нечего; любой другой код останавливает установку, а причина пишется в %ProgramData%\Domain OS\Logs. Единственное исключение это шаг с библиотеками (ниже).

Единственное исключение из правила «остановка при ошибке»: загрузка с сайтов производителей может не пройти по причинам вне ПК (сервер или соединение), части независимы, а шаг можно повторить когда угодно (Domain OS Setup: `DomainOS-Setup.exe --silent` ставит заново с опциями этого ПК, или следующее обновление). Сбои пишутся в runtimes.log и показываются проверкой как предупреждения.

## Опция

Опция `install-runtimes` «Visual C++, DirectX и 7-Zip» в Domain OS Setup (включена по умолчанию). Ставит Visual C++ 2015-2022 (x64 и x86), DirectX June 2010 и 7-Zip с сайтов Microsoft и 7-Zip. Нужен интернет.

## Как проверяется

Проверка читает `runtimes.log`: каждая строка FAILED последнего запуска = WARN (загрузка может не пройти по причинам вне ПК).

## Как вернуть

Откат возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше). Только эту опцию: снимите её в Domain OS Setup (раздел «Установка») и нажмите «Применить»; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/software.yml` (Domain OS tools), строка 8. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
