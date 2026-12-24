---
id: "hardware-pcie-link-of-the-graphics-card"
title: "Линия PCIe не читается"
section: "check"
area: "hardware-and-stability"
order: 1020
summary: "Список видеоустройств или их PCI-свойства не прочитались (ошибка в поле found), поэтому линия PCIe видеокарты не проверена."
sources: ["playbook/Executables/Check-DomainOS.ps1:1233"]
generated: true
---

**Область проверки:** Железо и стабильность  
**Статус:** WARN  
**Строка отчёта:** `PCIe link of the graphics card`

## Что это значит

Список видеоустройств или их PCI-свойства не прочитались (ошибка в поле found), поэтому линия PCIe видеокарты не проверена.

## Что делать

Запустите проверку снова от администратора.

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1233. Страница создана скриптом `tools/gen-kb.py`.
