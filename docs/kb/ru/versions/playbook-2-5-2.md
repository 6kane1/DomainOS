---
id: "playbook-2-5-2"
title: "Изменения Windows (15.12.2026)"
section: "versions"
area: "playbook"
order: 70
summary: "Domain OS Setup — единственный способ установить, проверить, обновить и откатить Domain OS."
sources: ["CHANGELOG.ru.md"]
generated: true
---

- **Domain OS Setup — единственный способ установить, проверить, обновить и откатить Domain OS.** До 2.5.1 включительно Domain OS ставился через AME Wizard: вы скачивали AME Wizard и `Domain-OS-<версия>.apbx`, выключали четыре главных переключателя в «Безопасности Windows» (с 2.3.0 AME Wizard просил об этом перед началом; Domain OS Defender не менял, мастеру нужно было только, чтобы он не мешал во время работы) и после перезагрузки включали их обратно, перетаскивали `.apbx` в AME Wizard, выбирали опции и запускали. AME Wizard сообщал, что плейбук не верифицирован (верификацию выдаёт команда AME, у проекта её не было). После перезагрузки открывалось «Что нового в Domain OS». Setup работает с включённым Defender.
- **Никаких россыпей скриптов на ПК.** До 2.5.1 включительно установка копировала скрипты в `Program Files\Domain OS\Tools`, а инструкцию по драйверам в `Program Files\Domain OS\Guide`, писала рядом список того, что может вернуть откат (`undo-allowlist.txt`), и клала в Пуск > Domain OS шесть ярлыков: «First steps (drivers)», «What's new in Domain OS», «Install runtimes», «Give Windows Update back its defaults», «Check Domain OS» и «Undo Domain OS». «Undo Domain OS» ставился сразу после сохранения состояния, до любых изменений. «Что нового» открывалось один раз при следующем входе через одноразовое задание, а очистка удалённых приложений ещё раз запускалась при следующем входе из записи `RunOnce`. Теперь Setup до любых изменений копирует себя в `Program Files\Domain OS\Setup` и сам несёт проверку, откат, инструкцию по драйверам и остальное. Обновление поверх 2.5.11 и старше удаляет папки Tools и Guide, старые ярлыки, одноразовые задания и записи `RunOnce`.
- **«Give Windows Update back its defaults»** (`Restore-Updates.ps1`) убран: снимите обе опции Центра обновления в Setup и нажмите «Применить».
- Скрипт меню правой кнопки `DomainOS-Menu.ps1` переехал из `Program Files\Domain OS\Tools` в `Program Files\Domain OS`.
- Откат был скриптом в «Пуске», его можно было запустить вручную с `-WhatIf`; пробный запуск отката теперь часть проверки.
- `DomainOS-Setup.exe --silent --undo`.
