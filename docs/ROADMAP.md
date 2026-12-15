# Roadmap

**English** | [Русский](ROADMAP.ru.md)

What is out, what testers run now and what comes next. No dates are promised: a stable release goes out only after
the test builds have run for some days on testers' PCs with different hardware. History of every version:
[CHANGELOG.md](../CHANGELOG.md).

## Released

| Part | Version | Notes |
|---|---|---|
| Domain OS (playbook) | 2.5.1 (14.12.2026) | installed with AME Wizard and `Domain-OS-<version>.apbx` |
| Domain OS Toolbox | 2.1.1 (14.12.2026) | shipped with the playbook; updates itself from the signed feed |
| Knowledge base | 15.12.2026 | [docs/kb](kb/README.md), on the website under /kb/: start, reference of every change, Toolbox, research, guides, Check results, versions |

Check Domain OS and Undo Domain OS are in Start > Domain OS.

## In testing

- **Domain OS Setup**, our own installer (version 2.5.12 with testers). One exe that installs, checks, updates and
  undoes Domain OS, in place of AME Wizard and the scripts in `Program Files\Domain OS\Tools`. Works with Defender
  on. Offers **Install again** after a Windows update changed the build. Not released: until it is, install with AME
  Wizard as described in the README.
- **Toolbox test builds.** The next Toolbox, delivered to testers through the sealed test feed.

Test builds go to invited testers only, not to the public releases.

## Planned

- **Domain OS Setup as the public installer**, after the test builds have run on testers' PCs with different hardware.
- **Screenshots of Domain OS Setup** in the README and on the website, with that release.

## How to influence it

A measured, repeatable result moves an item more than a request: use the
[Measurement](https://github.com/6kane1/DomainOS/issues/new?template=measurement.yml) form. Ideas:
[Idea](https://github.com/6kane1/DomainOS/issues/new?template=idea.yml). What was looked at and left out is listed in
the README ("Considered and left out").
