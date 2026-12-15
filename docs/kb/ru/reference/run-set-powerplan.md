---
id: "run-set-powerplan"
title: "Скрипт Set-PowerPlan.ps1"
section: "reference"
area: "power"
order: 30
summary: "План питания «Domain OS»: копия «Сбалансированного» с выключенными выборочной приостановкой USB и PCIe ASPM, дисплей и диск никогда не отключаются (настройка дисплея это удобство, а не производительность; владельцам O..."
sources: ["playbook/Configuration/Tasks/software.yml:63", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Скрипт Domain OS `Set-PowerPlan.ps1` (`playbook/Executables/Set-PowerPlan.ps1`), аргументы: `нет`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| запускается при установке | `power-plan` | все | [software.yml:63](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/software.yml#L63) |

## Зачем

План питания «Domain OS»: копия «Сбалансированного» с выключенными выборочной приостановкой USB и PCIe ASPM, дисплей и диск никогда не отключаются (настройка дисплея это удобство, а не производительность; владельцам OLED стоит задать тайм-аут). Настройки процессора как в «Сбалансированном». Прежний активный план запоминается; откат делает его снова активным и удаляет этот.

## Опция

Опция `power-plan` «Domain OS power plan: Balanced, no USB and PCIe power saving» (План питания Domain OS) в AME Wizard (включена по умолчанию). Сбалансированный план без засыпания USB и PCIe. Настройки процессора остаются как в обычном «Сбалансированном» плане Windows.

## Как проверяется

Проверка читает активный план питания: «Domain OS» = PASS; другой план сразу после установки = FAIL, позже INFO (ваш выбор).

## Как вернуть

Undo Domain OS возвращает то, что сделал скрипт, по сохранённому состоянию (подробности в разделе «Зачем» выше). Только эту опцию: примените плейбук ещё раз через AME Wizard и не отмечайте её; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/software.yml` (Domain OS tools), строка 63. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
