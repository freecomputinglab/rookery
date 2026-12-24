---
id: rookery-json-api-contract-says-its-urls-are-cb491aaa
short-id: cb4
title: JSON API contract says its URLs are root-relative
created-at: 2026-12-24T10:39:15+01:00
priority: 1
labels:
- feat-tui
- austringer
deps: []
closed: true
closed-at: 2026-12-24T10:41:12+01:00
---
## Goal

The static JSON API's contract says how its URLs resolve, and the code that writes it says what it is. Today `core/0.2.1/readme.md`'s "JSON API" section lists `href` in a Summary without saying it is relative to the SITE ROOT (it is: `.marrow.typ` builds the API at bundle root, where `ideas()` hrefs are depth 0), so a client or `rookery-server` could resolve it against the JSON file's own URL (`rookery/api/ideas/`) and get every link wrong. Idea names that differ only by case also collide as files on case-insensitive hosts (macOS, Windows), which the contract should warn about.

Paths are relative to the project root. Edit `core/0.2.1` in place. Read `CLAUDE.md` "Comment style" first.

## Facts

- The contract: `rg -nF '`Summary` = ' core/0.2.1/readme.md` (one hit, ~line 114), in the "JSON API" section.
- The writer: `rg -n --hidden -F 'if _export.final() {' core/0.2.1/.marrow.typ` (one hit, ~line 1012). The three comment lines directly above it describe the index page, not the export.
- `_api-segment` in `core/0.2.1/src/serial.typ` encodes bytes outside `[A-Za-z0-9._-]` as `%XX`; it preserves case.

## Steps

1. In the readme's "JSON API" section, add one sentence after the path list: every path in this contract, and every `href` inside it, is relative to the site root, never to the JSON file that carries it.
2. Add one sentence: names differing only by case map to distinct API paths, which collide as files on a case-insensitive file system; a site that must be served from one should not rely on case alone to tell ideas apart.
3. Above `if _export.final() {` in `.marrow.typ`, add a two-line comment: this writes the static JSON API (opt-in `export: true`), and its contract is the readme's "JSON API" section.

## Non-goals

- No change to the API's shape or to `_api-segment`.

## Touches

Touches: core/0.2.1/readme.md, core/0.2.1/.marrow.typ

## Verify

1. `cd core/0.2.1 && just test` prints "units OK".
2. `rg -n 'relative to the site root' core/0.2.1/readme.md` hits inside the "JSON API" section.