# Roadmap

**English** | [Русский](ROADMAP.ru.md)

What is out, what testers run now and what comes next. No dates are promised: a stable release goes out only after
the test builds have run for some days on testers' PCs with different hardware. History of every version:
[CHANGELOG.md](../CHANGELOG.md).

## Released

| Part | Version | Notes |
|---|---|---|
| Domain OS Setup | 1.0.0 | `DomainOS-Setup.exe`: the one way to install, check, update and undo Domain OS; works with Defender on; offers **Install again** after a Windows update |
| Domain OS (playbook) | 2.5.13 | installed with Domain OS Setup; Check and Undo are sections of Setup |
| Domain OS Toolbox | 2.1.2 | shipped with Domain OS; updates itself from the signed feed |
| Knowledge base | 15.12.2026 | [docs/kb](kb/README.md), on the website under /kb/: start, reference of every change, Toolbox, research, guides, Check results, versions |

Start > Domain OS holds **Domain OS Setup** and **Domain OS Toolbox**. How Domain OS was installed before Setup is in
the changelog.

## In testing

- **Setup and playbook test builds.** Through the sealed test list in Setup's Update section (tester key).
- **Toolbox test builds.** The next Toolbox, delivered to testers through the sealed test feed.

Test builds go to invited testers only, not to the public releases.

## Planned

- **Screenshots of Domain OS Setup** in the README and on the website.

## How to influence it

A measured, repeatable result moves an item more than a request: use the
[Measurement](https://github.com/6kane1/DomainOS/issues/new?template=measurement.yml) form. Ideas:
[Idea](https://github.com/6kane1/DomainOS/issues/new?template=idea.yml). What was looked at and left out is listed in
the README ("Considered and left out").
