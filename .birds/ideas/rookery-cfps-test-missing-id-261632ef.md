---
id: rookery-cfps-test-missing-id-261632ef
short-id: '26'
title: cfps test missing id
created-at: 2026-12-11T09:55:22+01:00
priority: 3
labels:
- fix-cfps-test-id
deps: []
closed: true
closed-at: 2026-12-11T10:51:19+01:00
---
# Fixes cfps's own test, which fails on a missing `id`

`just test` in `cfps/0.2.0/` (rookery, `/home/lox/code/_tangled/fcl.ohrg.org/rookery`) fails with "dictionary does not contain key
'id'" at `cfps/0.2.0/src/panel.typ:150`, in `let binds = _ideas-binds(ids: rows.map(r => r.id))`. The 0.1.1 tree
failed in exactly the same way before the 0.2.0 rename, so the bug predates the versioning work: some row in
`rows` (built from `ideas(tagged: want, match: "all", values: true)` at ~line 101, then re-sorted at ~line 142)
has no `id` key.

## Goal

`just test` passes in `cfps/0.2.0/`.

## Method

1. Make `@rookery/*:0.2.0` resolve locally first (rookery `CLAUDE.md`, "Local development against a live rheo
   project"): symlink each `~/.cache/typst/packages/rookery/<pkg>/0.2.0` to this checkout's `<pkg>/0.2.0`. Or set
   `TYPST_PACKAGE_PATH` to a scratch directory laid out as `rookery/<pkg>/0.2.0 -> <checkout>/<pkg>/0.2.0`.
2. Reproduce with `cd cfps/0.2.0 && just test`.
3. Find which row lacks `id`. Check what `ideas(..., values: true)` returns in core 0.2.0 (`core/0.2.0/src/`,
   `rg -n 'values' core/0.2.0/src`): the key may have been renamed, for example to `label`, or it may be missing
   only for some idea kinds. Fix cfps's read, not core, unless core is clearly wrong. If core is wrong, stop and
   report instead of editing core.
4. Fix it in `cfps/0.2.0/src/panel.typ` (or wherever the rows are built). Don't cut a new version directory: 0.2.0
   is unreleased.

## Verify

- `cd cfps/0.2.0 && just test` passes.
- `just check-versions` at the repo root passes.

Touches: cfps/0.2.0/src/panel.typ