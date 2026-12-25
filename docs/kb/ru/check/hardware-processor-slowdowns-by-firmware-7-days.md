---
id: "hardware-processor-slowdowns-by-firmware-7-days"
title: "Процессор замедлен прошивкой"
section: "check"
area: "hardware-and-stability"
order: 1170
summary: "В журнале System за последние 7 дней больше 3 сообщений Kernel-Processor-Power ID 37 («The speed of processor N in group G is being limited by system firmware»): прошивка держала процессор ниже полной частоты, обычно..."
sources: ["playbook/Executables/Check-DomainOS.ps1:1486"]
generated: true
---

**Область проверки:** Железо и стабильность  
**Статус:** WARN  
**Строка отчёта:** `Processor slowdowns by firmware (7 days)`

## Что это значит

В журнале System за последние 7 дней больше 3 сообщений Kernel-Processor-Power ID 37 («The speed of processor N in group G is being limited by system firmware»): прошивка держала процессор ниже полной частоты, обычно из-за нагрева или ограничения мощности. Windows пишет по событию на каждый процессор сразу, поэтому сообщения считаются по минутам; до 3 это INFO (несколько при запуске нормально). ID 35 и 55 (возможности управления питанием при запуске) не считаются.

## Что делать

Проверьте охлаждение: температуры под нагрузкой, крепление кулера, термопасту, продув корпуса. Проверьте ограничения мощности в BIOS (Intel PL1/PL2, AMD PPT/TDC/EDC или Eco mode); на ноутбуке тихий или батарейный режим из программы производителя. Затем поиграйте и запустите проверку снова.

## Ожидается

`none`

## Источник

`playbook/Executables/Check-DomainOS.ps1`, строки 1486. Страница создана скриптом `tools/gen-kb.py`.
