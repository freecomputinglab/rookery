---
id: rookery-bind-inline-search-index-rows-c2853207
short-id: c28
title: Bind inline search-index rows
priority: 2
labels:
- incremental-compile
deps:
- blocked-by:rookery-rebuild-search-from-the-label-index-6cbe8247
closed: true
---
Binds an inline search index to the notes it carries, so a narrowed `rheo watch` rebuild recompiles a page embedding `#search-index(mode: "inline")` (or a `tags:`-filtered index) when one of those notes changes.

Touches: search/0.1.1/src/corpus.typ

## Background

rheo (`/home/lox/code/_fcl/rheo`) narrows `rheo watch` rebuilds using LIGAMENTS (rheo's `docs/contract.md`, "Ligaments"): a vertebra BINDS keys and recompiles when another vertebra ATTACHING one of them changes its value. `@rookery/core` attaches per note `idea:<id>` (record without body), `ideas` (the same under one aggregate key), `idea-body:<id>` and `tag:<t>`. Package code is git-ignored: search with `rg --hidden --no-ignore` from the rookery root.

`@rookery/core` exports `_ideas-binds(tagged: none, filter: none, index: none, ids: (), body: true, page: auto)` (`rg --hidden --no-ignore -n '#let _ideas-binds' core/0.1.1/src/state.typ`, one hit): the bind content one query implies (`ideas` when `tagged` is none, else `tag:<t>` per tag; plus `idea:<id>` per id; plus `idea-body:<id>` per id unless `body: false`), empty off a vertebra, called inside `context`, and its content MUST be joined into what the caller returns. `search/0.1.1/src/filter-panel.typ` already imports it: `#import "@rookery/core:0.1.1": idea-row, ideas, _ideas-binds`.

`search-index(..)` in `search/0.1.1/src/corpus.typ` (`rg --hidden --no-ignore -n '^#let search-index\(' search/0.1.1/src`, one hit) has three return paths:
1. `mode == "asset" and tags == none` returns a `<script>` POINTER to the bundle-wide `index.json`; it embeds nothing per note, and the asset is rebuilt at bundle root every compile. This path needs NO bind. It is the path a large real site uses.
2. The `_rows-cache` path (find `let pre = _rows-cache.final().at(cache-key, default: none)`), taken when `tags == none` and the cache is filled, embeds every note's row in the page.
3. The fallback (find `let selected = search-ideas("", tags: tags, match: match)`) embeds the rows of a `tags:`-filtered (or uncached) query.

Paths 2 and 3 embed other vertebrae's notes into this page and bind nothing: `rg --hidden --no-ignore -n '_bind|_ideas-binds' search/0.1.1/src/corpus.typ` prints nothing.

## Steps

1. Import `_ideas-binds` from `@rookery/core:0.1.1` in `corpus.typ` (it imports core only transitively today; add a line `#import "@rookery/core:0.1.1": _ideas-binds`).
2. Path 2: join `_ideas-binds(ids: pre.map(r => r.id), body: body-search)` onto the returned `html.elem("script", ..)`. Check first that a `_rows-cache` row's `id` is the full note id (`idea:...`) that `@rookery/core`'s keys use; if it is not, report it rather than guess.
3. Path 3: join `_ideas-binds(tagged: tags, ids: selected.map(e => e.id), body: body-search)` onto that path's return. Same id check.
4. Leave path 1 untouched.
5. One- or two-line comments; never mention the tracker in code.

## Non-goals

- Do not change the JSON any path emits, or `search-index`'s parameters.
- Do not touch `search/0.1.1/.marrow.typ` or `_compress-corpus`; making the bundle-wide index cheaper is separate work.

## VERIFY

1. From `search/0.1.1`: `just test` passes (if it fails, run it on the nest `/home/lox/code/_tangled/fcl.ohrg.org/rookery/search/0.1.1` first and report a pre-existing failure rather than fixing it).
2. From `search/0.1.1/demo/rheo`: `just check` prints `demo/rheo OK`.
3. `rg --hidden --no-ignore -c '_ideas-binds' search/0.1.1/src/corpus.typ` reports at least 2.