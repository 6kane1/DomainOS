---
id: "folder-link-inside-the-data-folder-fullname"
title: "Ссылка внутри папки данных"
section: "check"
area: "domain-os-data-folder"
order: 230
summary: "Проверка обходит все файлы и папки внутри %ProgramData%\\Domain OS."
sources: ["playbook/Executables/Check-DomainOS.ps1:535"]
generated: true
---

**Область проверки:** Папка данных Domain OS  
**Статус:** FAIL  
**Строка отчёта:** `link inside the data folder: <FullName>`

## Что это значит

Проверка обходит все файлы и папки внутри %ProgramData%\Domain OS. Названный элемент является точкой повторного анализа (символическая ссылка или junction) и может перенаправить Domain OS на файлы вне защищённой папки.

## Что делать

Установите Domain OS снова через Domain OS Setup: установка удаляет там ссылки.

## Ожидается

`no links`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 535. Страница создана скриптом `tools/gen-kb.py`.
