---
id: rookery-csl-json-export-requires-a-citation-key-296010e1
short-id: '29'
title: CSL-JSON export requires a citation key
created-at: 2026-12-24T10:45:53+01:00
priority: 0
labels:
- feat-idea-kinds
- austringer
deps: []
closed: true
closed-at: 2026-12-24T10:51:48+01:00
---
## Goal

`citation-to-csl` never emits a CSL-JSON item with `id: none`; a citation row missing its `citation-key` tag fails the build with a message naming the row.

Paths are relative to the project root.

## Facts

- `bibtex/0.2.1/src/standard.typ`, `rg -nF 'id: t.at("citation-key", default: none)' bibtex/0.2.1/src/standard.typ` (~line 59). CSL-JSON requires `id`. `#citation` always sets `citation-key`, but a custom `mint:` (readme section on `mint`) can build rows without it.

## Steps

1. Before building the item, `assert` that the row's tags carry `citation-key`, with message `"@rookery/bibtex: citation '" + <row name> + "' has no citation-key tag, so it has no CSL-JSON id."`. Use `t.at("citation-key")` for `id` after that.
2. Add a panic case to the package's panic tests if it has them (`ls bibtex/0.2.1/test`); otherwise skip the test and say so in your report.

## Touches

Touches: bibtex/0.2.1/src/standard.typ, bibtex/0.2.1/test/

## Verify

1. `cd bibtex/0.2.1 && just test` passes.
2. `just validate-schemas` at the root exits 0.