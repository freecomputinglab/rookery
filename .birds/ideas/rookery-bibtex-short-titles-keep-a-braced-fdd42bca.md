---
id: rookery-bibtex-short-titles-keep-a-braced-fdd42bca
short-id: fdd
title: Bibtex short titles keep a braced surname token whole
created-at: 2026-12-24T12:26:18+01:00
priority: 1
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T12:28:37+01:00
---
`_surnames` in `bibtex/0.2.1/src/format.typ` (feeds `bib-title`) takes the last whitespace word of an unsplit `First Last` name. Once braces are kept in `citation-author` (verbatim since the braced-names change), `{von} Neumann` or `Ursula {Le Guin}` reads as `Neumann`/`Guin}`.

Touches: bibtex/0.2.1/src/format.typ, bibtex/0.2.1/test/units.typ

1. In `_surnames`' unsplit branch, split on whitespace outside brace groups, so a braced token is one word; strip braces for display.
2. Add `bib-title` asserts in `test/units.typ` for `author = {Ursula {Le Guin}}` → `Le Guin` and `{von} Neumann` → `von Neumann`.

Not in scope: CSL `_name` parsing (already brace-aware).

VERIFY: `cd bibtex/0.2.1 && just test` passes; `bd status <id>`.