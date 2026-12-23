---
id: rookery-drop-site-name-from-core-comments-6f39c3b2
short-id: 6f
title: Drop site name from core comments
created-at: 2026-12-18T11:21:39+01:00
priority: 1
labels:
- human
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:50:30+01:00
---
## Problem

Four comments in `core/0.2.0/src/` name the operator's personal site "waterline" as the site a measurement was taken on. The operator decided (see the decision bird "Decide on waterline in package comments") that shipped package source names no site: keep each number, describe the site instead. `core/0.2.0` is released and is never edited, so the change goes into core's NEXT version dir when one is cut. Cutting core cascades a patch dir into every package, so do not cut one for this alone.

The sites, in `core/<next>/src/` (find each with `rg -n waterline core/<next>/src`):

- `state.typ`: `convergence on the real waterline build, not placement`
- `state.typ`: `(327 on waterline)`
- `core.css`: `MEASURED on waterline's ohrg.org index at a 485px viewport`
- `idea.typ`: `on the real waterline build (1767`

## Steps

1. If no `core/` version dir newer than `0.2.0` exists, STOP and report; this bird waits for that cut.
2. In that newer dir only, replace each mention with a description that keeps the number, e.g. "a 1767-page site", "(327 on a large site)", "MEASURED on a large index at a 485px viewport", "convergence on a large real site". Change nothing else.

## VERIFY

```bash
rg -n waterline core/<next>/src     # no hits
just check-versions
```

Touches: core/<next>/src/state.typ, core/<next>/src/core.css, core/<next>/src/idea.typ