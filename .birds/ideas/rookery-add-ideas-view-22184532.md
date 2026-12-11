---
id: rookery-add-ideas-view-22184532
short-id: '22'
title: Add ideas-view
priority: 3
labels:
- incremental-compile
deps: []
closed: true
---
Adds `ideas-view`, a page-level view over the ideas corpus, so that a page rendering a filtered or complete set of notes automatically declares what it depends on for rheo's incremental ("narrowed") rebuilds, instead of leaving no trace that a prose edit elsewhere should recompile it.

## Background

rheo (the sibling repository `/home/lox/code/_fcl/rheo`) can narrow a `rheo watch` rebuild to only the vertebrae whose ligaments changed. A ligament is one of two things a vertebra emits after a compile: an ATTACH (a key plus the value it holds now) or a BIND (a key it depends on). When an attached key's value changes, every vertebra that binds that key recompiles.

`@rookery/core`'s existing `ideas()` function — `core/0.1.1/src/data.typ`, `#let ideas(tagged: none, match: "any", filter: none, sort: auto, index: none, values: false, body: true) = {`, anchor `rg -n '#let ideas\(' core/0.1.1/src/data.typ` from the rookery repo root, one hit, line 304 as of filing — reads the whole corpus and returns an array of rows. It cannot itself emit a bind: a Typst function cannot both return an array and emit content in the same call (a bind is a `#metadata(..)<rheo-ligament:bind>` element, and joining content with an array throws "cannot join content with array" — measured, and recorded in the comment directly above the function, lines 286-299). So any page that renders ideas it got from `ideas()` currently binds nothing, and goes stale under a narrowed rebuild whenever an idea elsewhere is added, retitled, retagged, or — for a page that shows bodies — reworded.

This was decided by the operator on 2026-10-08 (recorded in the retired waterline bird `wl-decide-how-listing-pages-bind-ideas-8177f649`, which this bird implements): add a second function, `ideas-view`, that wraps the same query and ALSO emits the binds the query implies, by taking a callback. It runs the query, calls the callback with the rows, and returns the callback's content joined with the binds.

Binding itself happens exactly the way `_idea-ligaments` already does it in `core/0.1.1/src/state.typ`: see `_bind`, anchor `rg -n '#let _bind\(key, page: auto\)' core/0.1.1/src/state.typ`, one hit, line 537 — `#let _bind(key, page: auto) = { let p = if page != auto { page } else { state("rheo-handle").get() }; [#metadata((page: p, key: key)) <rheo-ligament:bind>] }`. The bind's returned content must be joined into whatever the surrounding function returns — assigning it to an unused `let` was measured to compile cleanly but leave zero hits on a later `query()` read (see the comment around line 565 of the same file, on `_idea-ligaments`'s own `let _ = lig-rec.remove("raw")` discipline for the same reason).

## Touches

core/0.1.1/src/data.typ, core/0.1.1/src/state.typ, core/0.1.1/demo/pure/ligaments.typ

## Decisions already made — do not re-derive

- Signature: `ideas-view(tagged: none, match: "any", filter: none, sort: auto, index: none, values: false, body: true, fn)` — the same parameters `ideas()` takes, plus a trailing positional `fn`, a function taking the rows array and returning content.
- What it binds, by case:
  - Unfiltered (`tagged: none` and `filter: none`): bind the aggregate key `"ideas"` (the existing constant `_LIG-IDEAS` in state.typ, line 516).
  - `tagged:` given: bind `tag:<t>` (constant `_LIG-TAG`, `"tag:"`) for every tag named in `tagged`, for BOTH `match: "any"` and `match: "all"` — over-binding (binding a tag whose presence alone doesn't gate every returned row) is explicitly accepted as safe by the operator's decision; do not try to narrow it further.
  - `filter:` or `index:` given: these are predicates rheo cannot inspect from the outside, so bind `"ideas"`, the same as the unfiltered case.
  - In every case, ALSO bind `idea-body:<id>` (constant `_LIG-IDEA-BODY`) for every row the query actually returned, UNLESS `body: false` was passed — then bind no bodies at all, matching that a `body: false` row carries no `body` field for anything to depend on.
- The page to bind against is read from `state("rheo-handle").get()` inside the same `#context` the query itself already requires — the same pattern `_bind`'s own `page: auto` uses. Never make the caller pass a page.
- Add a private helper, `_ideas-binds`, in `state.typ` beside `_bind` — not duplicated in data.typ — that emits exactly the binds described above for one query's results. `ideas-view` (in data.typ) calls it and joins its content with `fn(rows)`.
- Plain `ideas()` is UNCHANGED by this bird. It stays available for code that only computes data and renders nothing (for example `_cfp-index()` in waterline, which this bird does not touch). `ideas-view` is additive, a second function beside it.
- `data.typ` is already re-exported transitively: `template.typ` line 21 is `#import "data.typ": *`, and `template.typ` itself is the last import in `lib.typ` (line 63, `#import "template.typ": *` — confirmed with `rg -n 'data.typ' core/0.1.1/src/*.typ`, which shows only `template.typ` importing it). So defining `ideas-view` in `data.typ` beside `ideas()` is sufficient to export it under `@rookery/core:0.1.1` — there is no separate export list to edit.
- There is no `core/0.1.1` readme or docs file to update: confirmed with `ls core/0.1.1/*.md`, which finds nothing.

## Steps

1. In `core/0.1.1/src/state.typ`, add `_ideas-binds` directly beside `_bind` (same anchor as above, line 537, right after it). Give it enough information to decide which of the three binding cases above applies — the same `tagged`/`match`/`filter`/`index` arguments `ideas()` itself takes — plus the array of ids the query actually returned and the `body` bool. Return the joined content of every bind call described above, built from the existing `_bind` helper and the existing `_LIG-IDEAS` / `_LIG-TAG` / `_LIG-IDEA-BODY` constants (lines 512-516). Do not invent new ligament key constants.
2. In `core/0.1.1/src/data.typ`, add `ideas-view` directly after `ideas()`'s closing brace (same anchor as above, line 304 is where `ideas()` opens — find its matching close). Reuse `ideas()`'s own validation (the same `_assert-tags`/`_assert-match`/`sort`/`index` checks it already calls — do not write a second copy of those messages) and its own query path (`_reg-final()`, `_tag-pred`, `_sort-ids`, the same `id -> rec` mapping). Call `fn` with the resulting rows array, and return `fn(rows) + _ideas-binds(..)` (joined content), inside the same `#context`-requiring discipline `ideas()` already documents in its own header comment.
3. In `core/0.1.1/demo/pure/ligaments.typ`, add assertions proving `ideas-view`'s binding behaviour, using the same `#context { query(<rheo-ligament:bind>)... }` pattern the file already uses (anchor `rg -n 'ligaments: #attaches.len' core/0.1.1/demo/pure/ligaments.typ`, one hit — the existing write-side section's closing summary line, just above the "THE READ SIDE" banner — insert before it). This file builds its existing fixtures by registering plain `#idea(..)` notes earlier in the file (see the read-side section's own `#idea("a", title: [Fresh A])[...]` and `#idea("ligament-note")[Placeholder.]`) and then querying — follow that same shape rather than hand-building `_idea-ligaments` records, since `ideas-view` runs the real query path (`_reg-final()`), not the raw ligament-record shape the write-side fixtures use. Assert, at minimum: (a) `ideas-view(fn: rows => [...])` with no `tagged`/`filter` produces a bind on key `"ideas"`; (b) `ideas-view(tagged: "<some tag you registered>", fn: ...)` produces a bind on key `"tag:<that tag>"` and no bind on key `"ideas"`; (c) `ideas-view(body: false, fn: ...)` produces no bind whose key starts with `"idea-body:"`; (d) the content `fn` returns is actually present in the realized document (for example, assert that a distinctive string your `fn` emits shows up via `query` or by checking the returned content directly).
4. Run `just test` from `core/0.1.1` and fix anything that fails before reporting done.

## Non-goals

- Do not change `ideas()`'s signature, return shape, or any of its existing callers.
- Do not touch `core/0.1.0` (the old, unmaintained version) at all.
- Do not implement the follow-up bird that rebinds rookery's own listing components (cfps, pinboard, timeline, search, slipshow) — that is a separate, dependent bird.
- Do not edit anything under `/home/lox/code/waterline`.

## VERIFY

1. `cd /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1 && just test` exits 0. (Runs `test/units.typ`, `test/inputs.typ`, and `demo/pure/ligaments.typ` — the file you added assertions to.)
2. `cd /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/demo/notes && just check` exits 0.
3. `cd /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/demo/rheo && just check` exits 0 (needs `rheo` on `PATH`).
4. The waterline full-build gate, which confirms this change does not break the real 1,767-page waterline build: `rsync -a --exclude build /home/lox/code/waterline/rookery/ /tmp/rv1-gate/rookery/`; in `/tmp/rv1-gate/rookery/rheo.toml`, under `[packages.rookery]`, replace the `repo = ...` line with `path = "/home/lox/code/_tangled/fcl.ohrg.org/rookery"` (this flight's own rookery checkout) and delete the `branch = "dev"` line; then from `/tmp/rv1-gate`: `rheo compile rookery --html --input today=2026-10-07 --iterations --build-dir /tmp/rv1-gate/build` must exit 0, print a `page(s)` summary of 1767 pages, and report 5 convergence iterations, in roughly 60 seconds. Afterwards delete `/tmp/rv1-gate` (the build directory alone is roughly 2GB). Never write into `/home/lox/code/waterline` itself.