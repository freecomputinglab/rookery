---
id: rookery-demo-pure-check-builds-before-it-greps-acf08dfc
short-id: acf
title: demo/pure check builds before it greps
created-at: 2026-12-26T20:05:38+01:00
priority: 0
labels:
- austringer
- silos
deps: []
closed: true
closed-at: 2026-12-26T23:19:58+01:00
---
## Goal

`just check` in `packages/core/0.2.2/demo/pure` greps the demo's built HTML but does not depend on `build`. On a clean checkout or a fresh flight it fails with a wall of FAILs. Make `check` build first, as `packages/search/0.2.3`'s `check: build` already does.

## Background (checked)

`rg -n '^(build|check):' packages/core/0.2.2/demo/pure/Justfile` shows `build:` (about line 50) and `check:` (about line 71), with no dependency between them. Read the comment above `check:` first. If it says on purpose that `check` must not rebuild, stop and report instead of changing it.

Touches: packages/core/0.2.2/demo/pure/Justfile

## Steps

1. Change `check:` to `check: build`.
2. Delete `demo/pure/build/` if it exists, then run `just check`. It must end `demo/pure OK`.

## Done when

`just check` passes from a clean `demo/pure`.

## Resolution

Not needed. `build` already ends with `@just check`, so `just build` is the entry point that builds and then checks. `check` on its own is only the grep half. Making `check` depend on `build` would recurse forever.