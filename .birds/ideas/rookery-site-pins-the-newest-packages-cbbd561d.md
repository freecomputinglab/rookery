---
id: rookery-site-pins-the-newest-packages-cbbd561d
short-id: cbb
title: Site pins the newest packages
created-at: 2026-12-26T15:34:39+01:00
priority: 2
labels:
- docs-site-repin
deps:
- blocked-by:rookery-calendar-sources-keep-undated-todos-via-94c5dbe5
closed: true
closed-at: 2026-12-26T15:58:54+01:00
---
## Problem

The docs site (`site/`, rookery.ohrg.org) imports older package versions than the ones it documents. It resolves `@rookery` from this checkout (`site/rheo.toml`: `[packages.rookery] path = "../packages"`), so the old directories still compile, but every import line a reader copies from the site names a stale version. `just bump` repins only inside `packages/`, never `site/` or `example/`, so nothing else fixes this.

At filing (2026-12-26), `rg -n '@rookery/[a-z]+:[0-9.]+' site` shows, among others: `@rookery/core:0.2.0` across `site/content/reference.typ` (20 hits), `concepts.typ` (5) and `_lib/prelude.typ`; `bibtex:0.2.0` and `timeline:0.2.0`; `search:0.2.1`, `slipshow:0.2.1`, `todos:0.2.1`, `cfps:0.2.1`, `pinboard:0.2.1`.

## Precondition

Bird 94 has landed and cut core 0.2.2 and its cascade (`ls packages/core` shows `0.2.2`). This bird depends on it so the site moves once, to the newest versions, instead of twice.

## Steps

1. For each package, take the newest directory: `for p in packages/*/; do echo "$(basename $p) $(ls $p | grep -E '^[0-9]' | sort -V | tail -1)"; done`. Expected after 94: core, bibtex, timeline 0.2.2; search, slipshow, pinboard, todos, cfps 0.2.3; events, courses 0.1.1.
2. Rewrite every `@rookery/<name>:<version>` under `site/` to that newest version (`rg -l '@rookery/' site | xargs sed -i -E ...`, or by hand). This includes import lines inside code blocks shown to readers.
3. In `CLAUDE.md`, fix the stale paths: the example `packages/search/0.2.0/` (use the newest search directory); "`core/0.1.0` is frozen history" becomes `packages/core/0.1.0`; "see `core/0.2.0/src/lib.typ`'s `_rheo-ctx()`/`_target()` helpers" must name the newest core and the file each helper is really in (`rg -n '^#let _target|^#let _rheo-ctx' packages/core/<newest>/src`).

## Non-goals

- Do not rename `site/content/packages/meetings.typ` or its `<rookery-meetings>` label, even though the page now documents `@rookery/events`; that is the operator's call.
- Do not edit anything under `packages/`, `example/` (bird 71 repins it), `docs/` or `docs/spikes/` (historical measurements keep their versions).

## Verify

1. `rg -n '@rookery/[a-z]+:[0-9.]+' site` lists only the newest version of each package.
2. `cd site && just build` succeeds.

Touches: site/content/**, CLAUDE.md