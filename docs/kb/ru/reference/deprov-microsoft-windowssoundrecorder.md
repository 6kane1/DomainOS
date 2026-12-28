---
id: "deprov-microsoft-windowssoundrecorder"
title: "Метка «не ставить снова»: Microsoft.WindowsSoundRecorder"
section: "reference"
area: "apps"
order: 840
summary: "Помечаются так же, как базовый список (с 2.5.11), чтобы обновление компонентов не вернуло их."
sources: ["playbook/Configuration/Tasks/apps.yml:125", "playbook/Executables/expected.json"]
generated: true
---

## Что меняется

Ключ реестра `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\Deprovisioned\Microsoft.WindowsSoundRecorder_8wekyb3d8bbwe`.

## Значение

| Значение | Опция | Сборки Windows | Где задано |
|---|---|---|---|
| ключ создаётся | `apps-max` | все | [apps.yml:125](https://github.com/6kane1/DomainOS/blob/main/playbook/Configuration/Tasks/apps.yml#L125) |

## Зачем

Помечаются так же, как базовый список (с 2.5.11), чтобы обновление компонентов не вернуло их.

Раздел файла: Максимум (выключено по умолчанию): ещё приложение Xbox и мелкие приложения Windows. Store остаётся (с 2.3.0).

## Опция

Опция `apps-max` «Убрать по максимуму» в Domain OS Setup (выключена по умолчанию). Вдобавок убирает приложение Xbox, Фото, Камеру, Часы и другие. Игры PC Game Pass ставятся и запускаются через приложение Xbox: если у вас подписка, не отмечайте. Службы Xbox для остальных игр остаются.

## Как проверяется

Проверка (раздел «Проверка» в Domain OS Setup и последний шаг установки) проверяет, есть ли ключ. Сразу после установки расхождение = FAIL (установка останавливается). Позже это обычная настройка, которую вы можете менять сами: тогда INFO «изменено после установки».

## Как вернуть

Undo удаляет эту метку, после чего Store снова может поставить приложение. Только эту опцию: снимите её в Domain OS Setup (раздел «Установка») и нажмите «Применить»; такое обновление вернёт то, что опция меняла (кроме удалённых приложений).

## Источник

Файл задач `playbook/Configuration/Tasks/apps.yml` (Preinstalled apps), строка 125. Карточка создана скриптом `tools/gen-kb.py` из этого файла и `expected.json`.
