---
id: rookery-core-unit-tests-comment-in-the-present-c5e1b2ef
short-id: c5e
title: Core unit tests comment in the present tense
created-at: 2026-12-24T10:42:14+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T10:46:40+01:00
---
## Goal

`core/0.2.1/test/units.typ` follows CLAUDE.md's "Comment style": comments say what each case pins and why, in the present tense, with no lab-notebook framing and no tracker ids.

Paths are relative to the project root. Read CLAUDE.md "Comment style" first.

## Facts

- `rg -n 'MEASURED|v6y' core/0.2.1/test/units.typ` lists the offending comments (header ~line 3, then ~46, 61, 196, 202, 221, 244, 273, 295, 348). They frame each case as a "MEASURED defect" or "MEASURED REGRESSION (v6y.7)" — history and an issue id.

## Steps

1. Rewrite each hit as a present-tense statement of the behaviour the case pins (e.g. "MEASURED defect: "The  marker" (two spaces) where `raw` fell through" becomes "A `raw` child contributes its text, so the title reads "The marker", not "The  marker""). Keep any concrete example string; drop "MEASURED", "defect", "regression" and the `v6y.7` id.
2. Rewrite the header (~line 3) to say what the file is.
3. Change comments only. No code line changes.

## Non-goals

- No other file.

## Touches

Touches: core/0.2.1/test/units.typ

## Verify

1. `cd core/0.2.1 && just test` prints "units OK".
2. `rg -n 'MEASURED|v6y' core/0.2.1/test/units.typ` prints nothing.