---
id: system-changes
title: Изменения системы
section: toolbox
area: system
order: 19
summary: Короткий список настроек Windows, у каждой из которых показаны действие, цена, точные значения и способ вернуть.
sources: [toolbox/app/src/pages/changes_page.cpp, toolbox/core/src/system/tweaks.rs, toolbox/core/src/ffi/pages/other.rs]
---
## Что делает

Открывает страницу с настройками Windows, которые применяет плейбук Domain OS. У каждой записи есть «Что», «Зачем», «Чем жертвуете» и точные значения реестра, а также своя кнопка **«Включить»** / **«Выключить»**. **«Включить все рекомендуемые»** включает все ещё не включённые записи. Ни одна запись не затрагивает Defender, Secure Boot, целостность памяти и античиты.

| Запись | Значения |
|---|---|
| Фоновая запись выключена (Game DVR) | `HKCU\System\GameConfigStore` `GameDVR_Enabled` = 0; `HKCU\Software\Microsoft\Windows\CurrentVersion\GameDVR` `AppCaptureEnabled` = 0, `HistoricalCaptureEnabled` = 0 |
| Ускорение указателя выключено | `HKCU\Control Panel\Mouse` `MouseSpeed`, `MouseThreshold1`, `MouseThreshold2` = "0" |
| Остаться на этом выпуске Windows | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` `TargetReleaseVersion` = 1, `ProductVersion` = "Windows 11", `TargetReleaseVersionInfo` = 26H2 на сборках 26200 и 26300, иначе выпуск, на котором работает этот ПК |
| Без драйверов из Центра обновления | `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate` `ExcludeWUDriversInQualityUpdate` = 1; `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching` `SearchOrderConfig` = 0 |

Чем жертвуете, как сказано на странице: «Записать последние моменты» (Win+Alt+G) больше не работает (запись вручную работает); указатель поначалу кажется медленнее на рабочем столе; новые выпуски Windows только после выключения записи (обновления безопасности приходят); драйверы ставятся с сайта производителя, а не из Центра обновления.

## Что записывает

- Значения реестра из таблицы.
- `%ProgramData%\Domain OS Toolbox\system-changes-backup.json` - значения, которые заменила каждая запись, сохраняются перед её включением.

## Как вернуть

- **«Выключить»** у записи возвращает сохранённые значения; если резервной копии нет (изменение сделал кто-то другой, например плейбук), пишутся значения Windows по умолчанию.
- «Сброс к заводским» в «Параметрах» выключает все записи, включённые в Toolbox. [Вернуть всё как было](kb:toolbox/put-everything-back) эти настройки не трогает.

## Когда не нужен

Когда плейбук уже применил эти настройки (тогда страница показывает их включёнными) или когда вам нужно то, чем пришлось бы пожертвовать, например автоматические обновления выпуска или драйверы из Центра обновления.
