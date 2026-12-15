---
id: "task-usageandqualityinsights-maintenancetask"
title: "Задача UsageAndQualityInsights-MaintenanceTask"
section: "reference"
area: "services"
order: 400
summary: "Эти задачи были замечены при входе и во время простоя в отчёте Domain Analyzer: перепись устройства, отчёты об использовании, телеметрия «устойчивого развития», проверка автозагрузки, проверки устранения неполадок, ди..."
sources: ["playbook/Configuration/Tasks/services-extended.yml:48", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Задача планировщика `\Microsoft\Windows\UsageAndQualityInsights\UsageAndQualityInsights-MaintenanceTask`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| отключить | всегда | все | [services-extended.yml:48](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/services-extended.yml#L48) |

## Зачем

Эти задачи были замечены при входе и во время простоя в отчёте Domain Analyzer: перепись устройства, отчёты об использовании, телеметрия «устойчивого развития», проверка автозагрузки, проверки устранения неполадок, диагностика занятого места на диске и энергоэффективности, WinSAT, отправка отчётов об ошибках. Специально оставлены: дефрагментация и TRIM, резервная копия реестра, точки восстановления, SysMain, синхронизация времени, Defender, Store. Перестают работать: автоматические советы Windows по устранению неполадок и оценка WinSAT.

Раздел файла: Задачи телеметрии по расписанию.

## Опция

Всегда: не опция, применяется при любом выборе.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) читает состояние задачи. Расхождение = FAIL; сразу после установки оно останавливает установку. Если службы или задачи нет в этой сборке Windows, результат SKIP.

## Как вернуть

Откат (раздел «Откат» в Domain OS Setup) возвращает значение, которое было до первой установки: состояние сохраняется перед первым изменением.

## Источник

Файл задач `playbook/Configuration/Tasks/services-extended.yml` (More services off), строка 48. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
