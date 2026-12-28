---
id: "undo-saved-state-f"
title: "Сохранённое состояние для отката отсутствует или непригодно"
section: "check"
area: "undo-domain-os"
order: 270
summary: "Откат возвращает Windows по файлу %ProgramData%\\Domain OS\\Undo\\state.json и его второй копии исходного состояния state.original.json."
sources: ["playbook/Executables/Check-DomainOS.ps1:558", "playbook/Executables/Check-DomainOS.ps1:562", "playbook/Executables/Check-DomainOS.ps1:567"]
generated: true
---

**Область проверки:** Откат Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `saved state <f>`

## Что это значит

Откат возвращает Windows по файлу %ProgramData%\Domain OS\Undo\state.json и его второй копии исходного состояния state.original.json. FAIL «there»: файла нет, хотя Domain OS установлен. FAIL «written by Domain OS»: файл является ссылкой или у него недоверенный владелец, откат его не примет. FAIL «readable»: JSON повреждён или обрезан.

## Что делать

Нет файла: без него откат не сможет вернуть Windows. Устанавливайте Domain OS снова через Domain OS Setup, только если уверены, что ПК всё ещё в состоянии до Domain OS; иначе обратитесь за помощью. Файл отвергнут: откат его не использует. Установите Domain OS снова через Domain OS Setup, установка починит папку. Не читается: state.original.json это вторая копия исходного состояния; обратитесь за помощью, прежде чем что-то удалять.

## Ожидается

`there`, `written by Domain OS (trusted owner, not a link)`, `readable`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 558, 562, 567. Страница создана скриптом `tools/gen-kb.py`.
