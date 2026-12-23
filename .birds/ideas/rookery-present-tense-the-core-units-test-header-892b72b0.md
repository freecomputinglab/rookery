---
id: rookery-present-tense-the-core-units-test-header-892b72b0
short-id: '89'
title: Present-tense the core units test header
created-at: 2026-12-23T17:46:16+01:00
priority: 2
labels:
- fix-core-comment-style
- austringer
deps: []
closed: true
closed-at: 2026-12-23T17:46:40+01:00
---
## Goal

The header comment of `core/0.2.1/test/units.typ` describes the file as it stands, per `CLAUDE.md` "Comment style". It says "Run it with `just test` from `rookery/0.6.0`" (a path that does not exist) and mentions "beads" (a tracker name).

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Edit only the header comment block at the top of `core/0.2.1/test/units.typ`.

## Steps

1. `rg -n 'rookery/0\.6\.0|beads' core/0.2.1/test/units.typ` (lines ~7 and ~17).
2. Say it runs with `just test` from `core/0.2.1`. Replace "demo-based beads" with what it means (e.g. "demo-based checks"). Keep every other fact in the header.

## Touches

Touches: core/0.2.1/test/units.typ

## Done when

`rg -n 'rookery/0\.6\.0|beads' core/0.2.1/test/units.typ` prints nothing and `cd core/0.2.1 && just test` prints "units OK".