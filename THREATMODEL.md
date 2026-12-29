# Threat model · Модель угроз

What Domain OS protects, against whom, how, and what is left. Kept next to [ARCHITECTURE.md](ARCHITECTURE.md);
update both with every change to a security-relevant part.

## Assets
1. **The user's Windows**: it must keep working and must always come back with Undo.
2. **Administrator rights**: the playbook runs as TrustedInstaller/administrator, Toolbox as administrator, Undo has a
   one-shot SYSTEM step. Nothing a standard user controls may steer them.
3. **The update channel**: only files the author published may be installed.
4. **Keys**: the update-signing main key (author's PC), the backup key (offline), the tester key (closed channel).
5. **The user's game account**: no anti-cheat must see Toolbox touch a protected game.
6. **Hardware**: GPU overclocking must not damage the card or leave the PC unbootable.
7. **The website and its payment links** (since 2026-12-01): the site only points to where money goes; the payment
   links must always be ours, and the download links must lead to the attested releases.

## Adversaries and what stops them

| # | Who / what | Attack | Mitigation | Tests |
|---|---|---|---|---|
| T1 | A program running as the **standard user** on the same PC | plants or changes Undo's state, a `.reg` export, Toolbox settings/backups, a link (junction/symlink) to steer an admin restore | data in `%ProgramData%\Domain OS` and `…\Domain OS Toolbox` with owner + ACL checked and repaired (`StateDir.Judge`, `Test-DomainOSFile`); files of a foreign owner or links are refused; Undo restores only allow-listed items (allow-list in Program Files); `.reg` import refuses anything outside its key, deletions, `..`, unknown types; restored values checked against what the program itself writes | Toolbox `base::state_dir` / `system::store` tests, Pester `Common`/`Undo`, fuzz: `folder_anyone_else_can_write_is_never_trusted`, `gpu_profile_file_of_any_content…`, Pester `Import-DomainOSRegFile fuzz` |
| T2 | **Network attacker** / a changed mirror | serves a fake feed or a changed exe | feeds signed (ECDSA P-256), signature checked before parsing; every download checked by size + SHA-256 from the signed feed; HTTPS only; feed size capped | `system::updater` tests, fuzz `feed_parser_accepts_only_valid_files` |
| T3 | **Stolen main signing key** | signs a malicious feed | backup key offline; key-rotation procedure (`toolbox/docs/REFERENCE.md` → *Update keys and key rotation*): a feed signed with the backup key ships a Toolbox that drops the main key | rotation tests in `system::updater` (`leaked_main_key_is_shut_out_by_the_backup_signed_rotation`, `revoked_key_is_rejected_others_still_work`) |
| T4 | **Leaked tester key** | reads test builds | only confidentiality of unfinished builds is lost; test builds are still signed feeds + SHA-256; new key = new seal | `sealed_files_open_only_untouched…` |
| T5 | **Compromised GitHub account / workflow** | pushes malicious code or a malicious release | `main` protected (PR + green tests, no force-push, also admins); actions pinned by SHA; release files attested (Sigstore) so a file not built by the workflow fails `gh attestation verify` | `tests.yml` area L (workflows pinned) |
| T6 | **Malformed driver data** (NVAPI/ADL tables, CfgMgr, CPU-set buffers) | crashes or out-of-range writes | parsers bounds-checked, values clamped to driver-reported ranges and program caps | fuzz `nvidia_clock_table…`, `amd_adapter_table…`, `interrupt_buffers_never_throw`, `cpu_set_and_cache_buffers_never_panic` |
| T7 | **Anti-cheat** | bans a user because Toolbox opened a protected game | `Guard`: games under a kernel anti-cheat are not opened (not even for reading), unless the user allows them in Game profile (six Easy Anti-Cheat games and VALORANT, two switches, off by default, each with a warning); anti-cheat processes never; measuring uses only kernel ETW | `engine::guard` tests, `manual_apis_refuse_denylisted_processes_without_opening_them` |
| T8 | **Unstable overclock** | crash loop at every boot | crash guard: a profile is not re-applied after an unexpected shutdown; values that crashed are remembered and marking them again asks first (1.16.0); AMD voltage only lowered; offsets capped | `gpu` tests (`start_decision_keeps_the_crash_guard`, `crashed_values_are_recognised_again`), `system::boot_guard` tests |
| T10 | **Someone who can write the site** (a stolen GitHub login or token, a compromised workflow such as the Discord bot's) | swaps the payment links on the Services page, or a download link, for their own | branch `gh-pages` protected by a ruleset: only the owner may update it, no force-push, no deletion (workflow tokens, including the Discord bot's `contents: write`, are refused); the site tests fail on any payment link that is not exactly one of the known Stripe / Ko-fi links and on any outside link to an unknown host; the payment links are also pinned in the Discord channel services and the Services page says to compare them and that we never send payment links in direct messages; no secrets or owner page on the public site; the owner's accounts use two-factor sign-in | site tests area J (`payment links are exactly the known Stripe / Ko-fi links (T10)`, `outside links go only to known sites (T10)`) |
| T9 | **Our own bug** | an install or Undo half done | install stops on any error; state saved before the first change; Undo keeps the state on any failure and can be run again; a real apply → undo round trip in CI on every change | `tests.yml` round trip, Pester |

## Not protected / residual risks (honest list)
- **An attacker who already has administrator rights** can do anything Domain OS can; out of scope.
- **A stolen main key until users update**: a client that has not yet received the rotation still trusts the main
  key. There is no threshold signing or offline root (TUF-style roles) yet.
- **The anti-cheat list is a blocklist**: an unknown game under a kernel anti-cheat is recognised by its loaded
  modules / running clients only; a new anti-cheat could be missed. No anti-cheat vendor has confirmed compatibility.
- **One maintainer + an AI co-author**, no external professional audit, no second human reviewer yet.
- **Tested on one real PC**; AMD overclocking has not met a real Radeon card.
- **The owner's GitHub account is the root of trust** for the code, the releases, the feeds and the site: a stolen
  owner login bypasses the `gh-pages` ruleset. Two-factor sign-in and the Discord pin make a swap visible, they do not
  make it impossible. The HTML itself is not signed (the update feeds are).
- **Framing**: GitHub Pages cannot send `frame-ancestors` / `X-Frame-Options`; a frame-busting script is not used
  because the site also opens inside Telegram (the bot's menu button), which frames it. The site has no actions to
  click-jack (payments happen on Stripe / Ko-fi).
- `DomainOS-Setup.exe` is not claimed to be byte-reproducible; the attestation binds the exact published file instead.

## Where to look first in a review
`playbook/Executables/DomainOS-Common.ps1` (file trust, allow-list, `.reg` import), `Undo-DomainOS.ps1`,
`Undo-AsSystem.ps1`, `toolbox/core/src/{system/updater,base/state_dir,engine/guard,gpu/profiles,gpu/nv_oc,gpu/amd_oc}.rs`,
`toolbox/core/src/ffi` (the C ABI the window calls), `.github/workflows/*`, `.github/actions/native-toolchain`,
`tests/lib/areas_ext.py` (area J: site, payment links, feeds). Reporting a vulnerability: [SECURITY.md](SECURITY.md).

---
Русский кратко: защищаем Windows пользователя, права администратора, канал обновлений, ключи, игровой аккаунт и
железо. Главные угрозы: программа обычного пользователя подкладывает файлы (папки с проверкой владельца и прав, откат
только по разрешённому списку), подмена обновлений (подписанные фиды + SHA-256), кража ключа (запасной ключ офлайн и
ротация), взлом GitHub (защита `main`, аттестации), античит (игры под античитом не открываются, пока пользователь сам не разрешит их в «Профиле игры»; по умолчанию выключено), нестабильный разгон
(защита от сбоев и память сбоев), подмена ссылок оплаты на сайте (ветка сайта защищена правилом, тесты сверяют ссылки оплаты, ссылки закреплены в Discord services). Честно не закрыто: уже имеющий права администратора злоумышленник, окно до
обновления клиентов после кражи ключа, список античитов как чёрный список, один мейнтейнер без внешнего аудита.
