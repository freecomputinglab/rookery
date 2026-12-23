---
id: rookery-demo-check-for-syndicate-updated-fn-2195d24f
short-id: '219'
title: Demo check for syndicate updated fn
created-at: 2026-12-23T17:42:22+01:00
priority: 2
labels:
- feat-idea-feeds
- austringer
deps: []
closed: true
closed-at: 2026-12-23T17:43:21+01:00
---
## Goal

Core's compiled demo proves a `syndicate: (updated: fn)` project puts the function's date into each `<feeds:item>` beacon's `updated`. Today the demo only compiles with `syndicate: true`, so the dictionary form is covered by unit tests of the helpers (`_syndicate-on`, `_syndicate-updated` in `core/0.2.1/src/state.typ`) but never by a real compiled beacon.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`; all edits in `core/0.2.1/demo/rheo/`. Read `CLAUDE.md` "Comment style".

## Steps

1. Read `core/0.2.1/demo/rheo/check.sh` step 7 (`rg -n 'feeds:item' core/0.2.1/demo/rheo/check.sh`) to see how it compiles the demo and greps the beacons, and find where the demo applies `syndicate: true` (`rg -n 'syndicate' core/0.2.1/demo/rheo`).
2. Add a second case that compiles with `syndicate: (updated: r => datetime(year: 2030, month: 1, day: 2))` (a fixed date no note uses as `created`) and asserts the beacon's `updated` carries `2030-01-02` while `created`-derived fields are unchanged. Prefer a sys-input or a second small entry file over duplicating the whole demo; copy whatever mechanism step 7 or the rest of `check.sh` already uses for variants. If no variant mechanism exists, add the minimal one and say so in your report.
3. Keep `just check` in `core/0.2.1/demo/rheo` the single entry point.

## Touches

Touches: core/0.2.1/demo/rheo/

## Done when

`cd core/0.2.1/demo/rheo && just check` exits 0, and temporarily changing the fixed date in the new case to one the grep does not expect makes it exit non-zero (revert after).