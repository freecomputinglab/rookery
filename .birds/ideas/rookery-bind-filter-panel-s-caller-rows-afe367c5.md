---
id: rookery-bind-filter-panel-s-caller-rows-afe367c5
short-id: af
title: Bind filter-panel's caller rows
priority: 2
labels:
- incremental-compile
deps: []
closed: true
---
Binds the rows `#filter-panel` renders even when the caller passes its own `rows:`, so a narrowed `rheo watch` rebuild recompiles a page whose panel shows a note that was edited.

Touches: search/0.1.1/src/filter-panel.typ

## Why

rheo (`/home/lox/code/_fcl/rheo`) narrows `rheo watch` rebuilds using LIGAMENTS (rheo's `docs/contract.md`, "Ligaments"): a vertebra BINDS keys and recompiles when another vertebra ATTACHING one of them changes its value. `@rookery/core` attaches per note `idea:<id>` (the record without its body) and `idea-body:<id>` (its raw body). Package code is git-ignored: search with `rg --hidden --no-ignore` from the rookery root.

`#filter-panel` (`search/0.1.1/src/filter-panel.typ`, `#let filter-panel(`) renders each row's `data-panel-text` attribute from `_row-haystack` (`search/0.1.1/src/base.typ`, `#let _row-haystack(r) = (`), which joins the row's label, name and BODY text. But it binds only when it ran its own query:

- `rg --hidden --no-ignore -n 'let used-own-query = rows == none' search/0.1.1/src` (one hit; landmark: inside `filter-panel`, under the comment "Only the fallback below runs its own `ideas()` query").
- `rg --hidden --no-ignore -n 'let binds = if used-own-query' search/0.1.1/src` (one hit, a few lines below, after the date sort).

A caller passing `rows:` gets no binds at all. A large consuming site's root `index.typ` does exactly that (`filter-panel(rows: rows, ..)` with `rows` from a plain `ideas()` call), so after a body edit elsewhere a narrowed rebuild leaves `index.html` with stale body text. Measured: the edited paper's word count reads 6153 in the narrowed output against 6162 in a full build.

Whatever the caller's query was, the panel itself renders these rows' records and bodies, so the panel is the right place to bind them. Membership (a NEW note that should join the caller's list) stays the caller's job, since only the caller knows its query.

## Steps

1. Keep the existing branch for `used-own-query` unchanged: `_ideas-binds(tagged: tag, ids: rows.map(r => r.id))`, which also binds the `ideas` aggregate or the tag keys for membership.
2. Replace its `else { [] }` arm with per-row binds and NO aggregate: for each row, `_bind(_LIG-IDEA + r.id)` and `_bind(_LIG-IDEA-BODY + r.id)`, joined. Do NOT call `_ideas-binds` here, because with no `tagged` it also binds the `ideas` aggregate, which would recompile the page on every note change anywhere. Guard the arm with `type(state("rheo-handle").get()) == str` (what `_ideas-binds` itself checks), returning `[]` otherwise. If `filter-panel`'s body at that point is not already inside `context`, wrap the bind expression in `context { .. }`.
3. Add `_bind, _LIG-IDEA, _LIG-IDEA-BODY` to the file's `@rookery/core:0.1.1` import (`rg --hidden --no-ignore -n '#import "@rookery/core:0.1.1": idea-row, ideas, _ideas-binds' search/0.1.1/src`, one hit). Check that core exports all three: `rg --hidden --no-ignore -n '#let _bind\(|#let _LIG-IDEA =|#let _LIG-IDEA-BODY =' core/0.1.1/src`. If one is not reachable from `@rookery/core:0.1.1`'s entrypoint, stop and report.
4. Rewrite the comment above `used-own-query` to describe the two arms in the present tense: the panel always binds the rows it renders, and only its own fallback query also binds membership. Follow this repo's comment style (no tracker ids, no history).
5. `r.id` is already the full `idea:<id>` form. `filter-panel` passes the same field to `_ideas-binds` in the existing arm.

## Non-goals

- Do not change `_ideas-binds`, core, or any other package.
- Do not change `data-panel-text`, `_row-haystack`, or what the panel renders.
- Do not edit any consuming site. Making its `index.typ` bind membership is the site owner's call.

## VERIFY

1. From `search/0.1.1`: `just check` passes. If a test suite fails with `Cannot find package 'linkedom'`, run `pnpm install --frozen-lockfile` in the flight's own `search/0.1.1` first.
2. From `search/0.1.1/demo/rheo`: `just check` prints `demo/rheo OK`, with no `ligaments harvest dropped malformed node(s)` warning in its output. This demo resolves `@rookery` from its own tree (`[packages.rookery] path = "../../../.."`), so it exercises the flight's code.
3. `rg --hidden --no-ignore -c '_LIG-IDEA-BODY' search/0.1.1/src/filter-panel.typ` reports at least 1.
4. Orchestrator only, not the worker: on a copy of a large consuming site pointed at the flight, after a body edit to a note listed on the root page, the narrowed `index.html` matches a full build's (modulo `loc-N`).