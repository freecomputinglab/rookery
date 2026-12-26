---
id: rookery-search-requires-the-core-that-emits-40d2128f
short-id: 40d
title: Search requires the core that emits Pagefind markup
created-at: 2026-12-26T23:19:15+01:00
priority: 1
labels:
- feat-search-pagefind
deps: []
closed: true
closed-at: 2026-12-26T23:19:49+01:00
---
## Goal

`@rookery/search` 0.2.3's Pagefind provider maps each Pagefind hit back to a note through `meta.id`, which only core 0.2.2's minted pages emit (`data-pagefind-meta="id:<note id>"`). Its manifest still declares `core = ">=0.2.0, <0.3.0"`, so the declared range admits cores whose pages produce no full-text hits, and nothing reports it. Raise the floor to the core that emits the markup, and say so in the readme.

## Background (checked)

- `packages/search/0.2.3/typst.toml`: `rg -n '^core = ' packages/search/0.2.3/typst.toml` gives one hit, about line 94, under `[tool.rookery.requires]`.
- The exact Typst import in `src/` already pins `@rookery/core:0.2.2`, so `just check-versions` (repo root) continues to pass with the narrower range. It checks that every pin sits inside its declared range.
- The readme's Pagefind section: `rg -n '^## Full-text search with Pagefind' packages/search/0.2.3/readme.md` gives one hit.
- Core emits the markup in `packages/core/0.2.2/.marrow.typ`. `rg -n --hidden 'data-pagefind-meta' packages/core/0.2.2` confirms it.

Touches: packages/search/0.2.3/typst.toml, packages/search/0.2.3/readme.md

## Steps

1. Change that line to `core = ">=0.2.2, <0.3.0"`.
2. In the readme's Pagefind section, add one sentence: the provider relies on the `data-pagefind-body` and `data-pagefind-meta` attributes that `@rookery/core` 0.2.2 adds to minted pages, so an older core yields no full-text hits.

## Done when

`just check-versions` at the repo root passes, and `rg -n 'core = ">=0.2.2' packages/search/0.2.3/typst.toml` gives one hit.