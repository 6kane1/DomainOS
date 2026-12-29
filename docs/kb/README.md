# Domain OS knowledge base

**English** | [Русский](README.ru.md)

One source for everything a user of Domain OS may need: GitHub shows these files as they are, the site takes its texts from them. Pages of their own are at `/kb/<section>/<id>.html` (Russian under `/ru/kb/`); the addresses of the reference, the versions, installing, undo and most guides and research lead to the site's Changes, Changelog, Install, Undo and Articles pages. The Discord channel of the knowledge base is archived. Every article exists in English (`en/`) and Russian (`ru/`) with the same id.

## Map

| Section | Folder | What is inside | How it is made |
|---|---|---|---|
| Getting started | `start/` | What Domain OS is, which PC, install with Domain OS Setup, first steps, update and options, undo | written by hand |
| Guides | `guides/` | 1% low, CS2 stutters, CS2 with FACEIT, DPC latency, thread waits, interrupts by hand, measuring yourself | written by hand (the site guides as text) |
| Reference of changes | `reference/` | One card per change of the playbook, by area (privacy, services, updates, gaming, interface, apps, power, tools): what, the value, the option, why, where it is set (file:line), how Check verifies it, how it is undone | **generated** by `tools/gen-kb.py` |
| Toolbox tools | `toolbox/` | One card per tool of Domain OS Toolbox: what it does, what it writes, how to put it back, when you do not need it | written by hand from the Toolbox source |
| Check results | `check/` | One page per kind of WARN or FAIL of the check: what it means and what to do | **generated** by `tools/gen-kb.py` |
| Research | `research/` | One article per study: question, method, numbers, verdict, limits | written by hand from the measurements |
| Versions | `versions/` | One page per version of the playbook and Toolbox | **generated** from `CHANGELOG.md` / `CHANGELOG.ru.md` |

## File format

Markdown with a small front matter:

```
---
id: install
title: Install with Domain OS Setup
section: start
area: (optional: the area or group inside the section)
order: 30
summary: One sentence.
sources: [README.md, playbook/playbook.conf]
---
## First heading
```

Links between articles: `[text](kb:section/id)`. The body uses `##` / `###` headings, paragraphs, lists, pipe tables, code; no HTML.

## Building

- `python3 tools/gen-kb.py` rewrites `reference/`, `check/` and `versions/` in both languages from the task files (`playbook/Configuration/Tasks/*.yml`), `playbook/Executables/expected.json`, `playbook/playbook.conf` (the option names and defaults), `setup/src/setup.cpp` (the option titles and short descriptions Domain OS Setup shows, English and Russian), `playbook/Executables/Check-DomainOS.ps1` and the changelogs. Run it after every change of those files (after `tools/gen-expected.py`). Deterministic: the same sources give the same files.
- The hand-written texts of the generated pages are in `_i18n/`: `why.json` (the cleaned English and the Russian of every comment block of the task files) and `check.json` (title, meaning and fix of every check result, both languages). When a comment in a task file changes, `python3 tools/gen-kb.py --missing` lists the blocks without a translation; until then the English card shows the comment as it is and the Russian card the English text with a note.
- `python3 tools/kb-site.py --out <folder> --site <site checkout>` renders the pages in the site's look (header, footer, `site.css`), with a sidebar, breadcrumbs, prev/next and a search box (`kb/kb.js` + `kb/search-en.json` / `search-ru.json`; no inline script, so the site's Content-Security-Policy needs only `'self'`).
- `python3 tools/kb-discord.py <forum channel id> --dry` (not used now: the channel is archived) shows the forum threads it would create (title, summary, link); without `--dry` it posts them with the bot token from `DISCORD_BOT_TOKEN` and remembers what it posted.

## Rules for the texts

Plain technical language for experienced users. No marketing, no FPS promises, no comparisons with other builds or projects. English and Russian say the same thing. Only facts that are in the sources; what is not verified is marked as such.
