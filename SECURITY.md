# Security policy · Безопасность

**Русская версия — ниже.**

## Reporting a vulnerability

Please report security problems **privately**, not in a public issue or Discord channel:

- **GitHub private report** (preferred): the repository's **Security** tab → **Report a vulnerability**
  (https://github.com/6kane1/DomainOS/security/advisories/new). Only the maintainer sees it.
- Or a direct message on Discord to the developer, **kanenocap** (server: https://discord.gg/wBGsV7WEpm).

Include what you found, how to reproduce it, and which version (Domain OS Setup, playbook, Toolbox) it affects. We answer within a few
days, fix confirmed problems first in a test build, and credit you in the release notes if you want.

## What counts

Anything that lets a **standard user, a network attacker or a crafted file** make Domain OS Setup, the playbook, Undo or the Toolbox
do something it should not; a way to get an unsigned update installed; a way to change the website's payment or
download links. The threat model and its known limits are in [THREATMODEL.md](THREATMODEL.md).

Not in scope: an attacker who already has administrator rights; problems in Windows or third-party
services themselves.

## Payment links

The only payment links are on the website's Services page and pinned in the Discord channel `services`. We never
send payment links in direct messages. If a link differs, do not pay and tell us.

---

## Как сообщить об уязвимости

Сообщайте о проблемах безопасности **закрыто**, не в открытом issue и не в общем канале Discord:

- **Закрытый отчёт на GitHub** (лучше всего): вкладка **Security** репозитория → **Report a vulnerability**
  (https://github.com/6kane1/DomainOS/security/advisories/new). Его видит только разработчик.
- Или личное сообщение в Discord разработчику, **kanenocap** (сервер: https://discord.gg/wBGsV7WEpm).

Опишите, что нашли, как это повторить и в какой версии (Domain OS Setup, плейбук, Toolbox). Отвечаем в течение нескольких дней,
подтверждённые проблемы сначала исправляем в тестовой сборке и, если хотите, указываем вас в описании выпуска.

Что считается уязвимостью: всё, что позволяет **обычному пользователю, атакующему в сети или подготовленному файлу**
заставить Domain OS Setup, плейбук, откат или Toolbox сделать то, чего они не должны; установить неподписанное обновление; подменить
ссылки оплаты или скачивания на сайте. Модель угроз и её честные ограничения: [THREATMODEL.md](THREATMODEL.md).

Ссылки на оплату есть только на странице «Услуги» сайта и в закрепе канала `services` в Discord. Мы никогда не
присылаем ссылки на оплату в личные сообщения.
