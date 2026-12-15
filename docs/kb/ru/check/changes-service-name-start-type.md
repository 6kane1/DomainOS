---
id: "changes-service-name-start-type"
title: "Тип запуска службы отличается"
section: "check"
area: "expected-changes"
order: 50
summary: "Значение Start службы (0 boot, 1 system, 2 automatic, 3 manual, 4 disabled) не то, что задаёт плейбук."
sources: ["playbook/Executables/Check-DomainOS.ps1:373", "playbook/Executables/Check-DomainOS.ps1:375", "playbook/Executables/Check-DomainOS.ps1:376"]
generated: true
---

**Область проверки:** Изменения плейбука  
**Статус:** WARN/FAIL  
**Строка отчёта:** `service <Name> start type`

## Что это значит

Значение Start службы (0 boot, 1 system, 2 automatic, 3 manual, 4 disabled) не то, что задаёт плейбук. Три случая: WARN у шаблона пользовательской службы, который Windows не даёт изменить (помечен [check: warn]); WARN у службы, которую выключила опция, а после установки её снова включили (пользователь, программа или обновление Windows); FAIL во всех остальных случаях.

## Что делать

WARN (шаблон пользовательской службы): Windows не дала изменить тип запуска этого шаблона, функция остаётся доступной. Делать ничего не нужно. WARN (опция): опция '<option>' выключила службу, а потом её включили снова: вы, программа или обновление Windows. Если это были не вы, примените плейбук снова. FAIL: Примените плейбук снова (AME Wizard и `Domain-OS-<версия>.apbx`).

## Ожидается

`<Startup> (0 boot, 1 system, 2 automatic, 3 manual, 4 disabled)`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 373, 375, 376. Страница создана скриптом `tools/gen-kb.py`.
