---
id: rookery-bind-the-todos-views-20ceb05b
short-id: '20'
title: Bind the todos views
priority: 3
labels:
- incremental-compile
deps: []
closed: true
---
Binds every `@rookery/todos` view to the todos it renders, so a narrowed `rheo watch` rebuild recompiles a todo list, table, deck or blocked-by line when a todo elsewhere is added, closed, retitled or re-dated.

Touches: todos/0.1.1/src/views.typ, todos/0.1.1/src/table.typ, todos/0.1.1/src/search.typ, todos/0.1.1/src/deck.typ, todos/0.1.1/src/fields.typ

## Background

rheo (`/home/lox/code/_fcl/rheo`) narrows `rheo watch` rebuilds using LIGAMENTS (rheo's `docs/contract.md`, "Ligaments"): a vertebra BINDS keys and recompiles when another vertebra ATTACHING one of them changes its value. `@rookery/core` attaches per note `idea:<id>` (record without body: title, tags AND tag values, so a todo's state and dates), `ideas` (the same records under one aggregate key, so any note's record changing changes it), `idea-body:<id>` and `tag:<t>`. Package code is git-ignored: search with `rg --hidden --no-ignore` from the rookery root.

`@rookery/core` exports `_ideas-binds(tagged: none, filter: none, index: none, ids: (), body: true, page: auto)` from `core/0.1.1/src/state.typ` (`rg --hidden --no-ignore -n '#let _ideas-binds' core/0.1.1/src/state.typ`, one hit). It returns the bind content for one query: `ideas` when `tagged` is `none` (or `filter`/`index` is given), else `tag:<t>` per tag; plus `idea:<id>` per id; plus `idea-body:<id>` per id unless `body: false`. It returns empty content off a vertebra (a paged build), and must be called inside a `context`. Its content MUST be joined into what the function returns; a bind left in an unused `let` is silently lost. Other packages import it by name, as `cfps/0.1.1/src/panel.typ` does: `#import "@rookery/core:0.1.1": ideas, _ideas-binds`.

Every todos view reads `todos()` (`todos/0.1.1/src/graph.typ`, `rg --hidden --no-ignore -n '^#let todos\(\)' todos/0.1.1/src/graph.typ`, one hit), which is an UNFILTERED `ideas()` joined with tag data, usually through `todo-graph()` (same file). `todos()` and `todo-graph()` are data functions and stay unbound. The views that render them bind nothing today: `rg --hidden --no-ignore -n '_bind|ligament' todos/0.1.1/src` prints nothing.

## The sites

Each binds UNFILTERED (no `tagged`), because the graph reads the whole corpus: dependency edges and blockers can point at todos the view does not itself list. `ids:` is the ids of the rows the view renders. `body:` is `true` only where the view renders body text; read each view to decide, and say in your report what you chose per site.

1. `views.typ`: `todos-list`, `todos-ready`, `todos-blocked`, `todos-stale`, `todos-stats`, `todo-graph-view`. Anchor each with `rg --hidden --no-ignore -n '^#let todos-list\(' todos/0.1.1/src/views.typ` and the same for the others (one hit each). Several take `windows: true`, which renders bodies through `window`; bind bodies only when `windows` is true.
2. `table.typ`: `todo-table` (`rg --hidden --no-ignore -n '^#let todo-table\(' todos/0.1.1/src/table.typ`, one hit). It takes `rows:` and `corpus:`. Bind only when it ran `todos()` itself, i.e. `rows == none` or `corpus == none` (find `let all = if rows != none { rows } else { todos() }`). A caller passing both already ran its own query and binds at its own call site; add one comment line saying so.
3. `search.typ`: `todos-search` (`rg --hidden --no-ignore -n '^#let todos-search\(' todos/0.1.1/src/search.typ`, one hit).
4. `deck.typ`: `todo-slipshow` (`rg --hidden --no-ignore -n '^#let todo-slipshow\(' todos/0.1.1/src/deck.typ`, one hit) ends in `slipshow(..(keys + named))`. `@rookery/slipshow`'s `slipshow()` already binds what IT queried, but `todo-graph()` here also orders and connects slides from the whole corpus, so join `_ideas-binds(body: false)` (no ids: the aggregate alone) onto that return value.
5. `fields.typ`: `todo-blocked-by(deps)` (`rg --hidden --no-ignore -n '^#let todo-blocked-by\(' todos/0.1.1/src/fields.typ`, one hit) renders inside a todo's own note, listing which deps are still open. It reads only its deps, so bind `_ideas-binds` is too broad here: join one `idea:<id>` bind per dep id instead. `@rookery/core` exports `_bind(key, page: auto)` and `_LIG-IDEA` (`"idea:"`); the dep ids `blockers-of` works with are the same full ids (`idea:...`) the registry uses — confirm by reading `blockers-of` in `graph.typ`, and if they are not full ids, report rather than guess. Guard with `type(state("rheo-handle").get()) == str` as `_ideas-binds` does.

## Steps

1. Add `_ideas-binds` (and, for `fields.typ`, `_bind, _LIG-IDEA`) to each file's `@rookery/core:0.1.1` import. `views.typ`, `table.typ` and `graph.typ` already import from it; `search.typ`, `deck.typ` and `fields.typ` reach core only through `graph.typ`'s `*`, which does not re-export core names — add a direct import line in each.
2. At each site, compute the binds inside the function's existing `context` and join them into every content value it returns, as `cfps/0.1.1/src/panel.typ`'s `panel()` does with `+ binds` (`rg --hidden --no-ignore -n '\+ binds' cfps/0.1.1/src/panel.typ`).
3. Comments: one or two lines; never mention the tracker (no "bird", ids, titles).

## Non-goals

- Do not touch `todos()`, `todo-graph()`, `priority-scale()` or `todos-validate` (it renders validation output about the graph, not todos; leave it and say so in your report).
- Do not change anything any view renders; binds are invisible metadata.
- Do not touch `@rookery/core` or `@rookery/slipshow`.

## VERIFY

1. From `todos/0.1.1`: `just test` passes. If it fails, run it on the nest (`/home/lox/code/_tangled/fcl.ohrg.org/rookery/todos/0.1.1`) first; report a failure present there rather than fixing it. (`cfps` tests currently fail on a machine-local package-cache gap for `@rookery/todos:0.1.1`; that is not this package's test.)
2. From `todos/0.1.1`: `just check` passes with no `ligaments harvest dropped malformed node(s)` warning in its output.
3. `rg --hidden --no-ignore -c '_ideas-binds' todos/0.1.1/src` reports hits in views.typ, table.typ, search.typ and deck.typ.
4. Orchestrator (not the worker): full-build gate of a large real consuming site (one using `todo-table`, `todos-list` and `todo-slipshow`) against the flight, byte-identical HTML to `dev` on the same tree, 5 iterations.