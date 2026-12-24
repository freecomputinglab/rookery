---
id: rookery-bind-idea-body-and-ideas-outline-c1130935
short-id: c1
title: Bind idea-body and ideas-outline
priority: 3
labels:
- incremental-compile
deps:
- blocked-by:rookery-bind-page-level-windows-bodies-and-tags-919d8c59
closed: true
---
Binds `idea-body()` and `ideas-outline()` to the notes they render, so a narrowed `rheo watch` rebuild recompiles a page using either when those notes change.

Touches: core/0.1.1/src/window.typ, core/0.1.1/src/outline.typ, core/0.1.1/demo/pure/ligaments.typ

## Background

rheo (`/home/lox/code/_fcl/rheo`) narrows `rheo watch` rebuilds using LIGAMENTS (rheo's `docs/contract.md`, "Ligaments"): a vertebra BINDS keys, and recompiles when a vertebra ATTACHING one of them changes its value. `@rookery/core` attaches per note `idea:<id>` (record without body: title, tags and tag values), `ideas` (the same under one aggregate key, so ANY note's record changing changes it), `idea-body:<id>` and `tag:<t>` (membership). Search with `rg --hidden --no-ignore`; package code is git-ignored.

`core/0.1.1/src/state.typ` already has the helpers:
- `_bind(key, page: auto)` emits one bind for the current vertebra (`rg --hidden --no-ignore -n '#let _bind\(key' core/0.1.1/src/state.typ`, one hit);
- `_ideas-binds(tagged: none, filter: none, index: none, ids: (), body: true, page: auto)` emits the binds one query implies: `ideas` when unfiltered or when `filter`/`index` is given, else `tag:<t>` per tag; plus `idea:<id>` per id, plus `idea-body:<id>` per id unless `body: false`. It emits nothing when there is no vertebra handle (a paged build), and must be called inside a `context`. Its returned content MUST be joined into what the caller returns; a bind assigned to an unused `let` is lost.

Both functions below already run inside `context` and import `state.typ` (`#import "state.typ": *` at the top of each file), and bind nothing today:

1. `idea-body(name, unfurl:, limit:)` in `core/0.1.1/src/window.typ` (`rg --hidden --no-ignore -n '#let idea-body\(name' core/0.1.1/src/window.typ`, one hit) renders one note's body by id. It emits no window marker, so neither the backlink walk nor the `.marrow.typ` binds see it.
2. `ideas-outline(title:, depth:, scope:, tagged:, match:, filter:)` in `core/0.1.1/src/outline.typ` (`rg --hidden --no-ignore -n '^#let ideas-outline\(' core/0.1.1/src/outline.typ`, one hit) lists notes. With `scope: "rookery"` it lists every note in the rookery; with `scope: "page"` only those written on the current page.

## Steps

1. In `idea-body`, once `id` is resolved and found in `reg`, compute `let binds = if type(state("rheo-handle").get()) == str { _bind(_LIG-IDEA + id) + _bind(_LIG-IDEA-BODY + id) } else { [] }` and join `binds` into BOTH returned branches (html/epub and paged). Do not use `_ideas-binds` here: with no `tagged` it would also bind the `ideas` aggregate, recompiling the page on every note's change. A body that transcludes further windows needs nothing more; those are bound through the transcluded note's own `rec.links`.
2. In `ideas-outline`, for `scope: "rookery"`, join `_ideas-binds(tagged: tagged, filter: filter, ids: <ids of the entries actually listed>, body: false)` into the returned content (an outline shows titles, not bodies). For `scope: "page"` bind nothing: it lists only notes from its own page, which recompile with it.
3. In `core/0.1.1/demo/pure/ligaments.typ`, near the existing `ideas-view` scenarios (`rg -n 'ideas-view\(' core/0.1.1/demo/pure/ligaments.typ`), add one `#context idea-body("<a note registered there>")` and one `#context ideas-outline(tagged: "<a tag registered there>")` as their own top-level calls (that file notes that emitting and querying in the same `context` is one pass behind), then assert in the later query block that `idea-body:idea:<that note>` and `tag:<that tag>` binds exist. The file already sets `state("rheo-handle")` before those scenarios; check.
4. One- or two-line comments only; never mention the tracker in code.

## Non-goals

- Do not change what either function renders.
- Do not touch `#window` itself or `.marrow.typ`.
- Do not add new ligament keys.

## VERIFY

1. From `core/0.1.1`: `just test` prints `units OK`.
2. From `core/0.1.1/demo/rheo`: `just check` shows the same failure lines as on the nest (`/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/demo/rheo`, pre-existing: footnote marker, three `.idea-page-refs`, Knuth count) and no new ones.
3. Orchestrator (not the worker): full-build gate of a large real consuming site against the flight, byte-identical HTML to `dev` on the same tree, 5 iterations.