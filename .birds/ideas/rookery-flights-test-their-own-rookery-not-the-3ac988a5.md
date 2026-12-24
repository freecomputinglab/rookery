---
id: rookery-flights-test-their-own-rookery-not-the-3ac988a5
short-id: 3ac
title: Flights test their own rookery, not the nest's
created-at: 2026-12-24T10:42:14+01:00
priority: 1
labels:
- austringer
- human
deps: []
closed: true
closed-at: 2026-12-24T12:27:31+01:00
---
## Problem

`just link-cache` makes `~/.cache/typst/packages/rookery` a symlink to the MAIN checkout (root `Justfile`, recipe `link-cache`, which refuses to run inside `.birds/workspaces/`). So inside a birds flight, every `@rookery/<pkg>:<v>` import resolves to the nest's code, not the flight's. A flight that edits `core` and then runs `courses/0.1.0`'s tests (or `just validate-schemas`, whose `courses/0.1.0/test/events.typ` imports `@rookery/core:0.2.1`) tests the old core and passes regardless.

## Solution

Give the test recipes a way to resolve `@rookery` from the checkout they run in. One shape that has worked in rheo's feeds work: point `XDG_CACHE_HOME` at a scratch dir whose `typst/packages/rookery` links `$PWD` (the repo root of whichever checkout runs it), for the duration of the recipe. Typst's own `--package-cache-path` / `TYPST_PACKAGE_CACHE_PATH` is the other route, if every recipe compiles with plain `typst` (check whether `rheo compile` honours it).

## Decide

- Scratch `XDG_CACHE_HOME` per recipe, or `TYPST_PACKAGE_CACHE_PATH`, or a `just` variable every recipe reads.
- Whether `@rheo/*` and other namespaces then need the real cache too (a scratch cache must link or copy them, or compiles needing them fail).

## Done when

From inside a flight, introduce a deliberate break in `core/0.2.1/src/lib.typ`, and `cd courses/0.1.0 && just test` fails; revert it and the test passes.
## Decision

Mechanism: recipes build a scratch `XDG_CACHE_HOME` whose `typst/packages/rookery` links the checkout the recipe runs in. Every other namespace in that scratch cache symlinks to the matching entry in the real `~/.cache/typst/packages`, so nothing re-downloads.

The operator confirmed this bird for an agent.
