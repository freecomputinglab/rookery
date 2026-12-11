---
id: rookery-todos-onto-descends-542ed114
short-id: '54'
title: todos onto descends
created-at: 2026-12-10T22:06:51+01:00
priority: 3
labels:
- feat-idea-descends
deps:
- blocked-by:rookery-core-descends-relation-0ed80452
closed: true
closed-at: 2026-12-11T12:22:26+01:00
---
# Moves `@rookery/todos` from `deps:` onto core's `descends:`

Goal: todos are ordered by core's `descends:` relation (added to `#idea` by the core bird this one
depends on) instead of todos' own `deps:` argument and its `todo-deps` tag. `#todo(descends: …)`
replaces `#todo(deps: …)`. Blocking, the table's dependency order, the graph's layers, the deck's rail
curves and the views all read `descends` off the idea rows. `deps:` is gone: passing it panics with a
pointer to `descends:`. This edits `todos/0.2.0` **in place** (unpublished). Do not run `just bump`.

Touches: todos/0.2.0/src/todo.typ, todos/0.2.0/src/tags.typ, todos/0.2.0/src/graph.typ, todos/0.2.0/src/fields.typ, todos/0.2.0/src/table.typ, todos/0.2.0/src/deck.typ, todos/0.2.0/src/views.typ, todos/0.2.0/.marrow.typ, todos/0.2.0/test/, todos/0.2.0/demo/, todos/0.2.0/readme.md, slipshow/0.2.0/examples/dag/content/corpus.typ, cfps/0.2.0/src/cfp.typ, site/content/packages/todos.typ

**Also the docs page (added 2026-12-11).** `site/content/packages/todos.typ` now documents todos in full,
including `deps:`, "Blocked by", `blockers-of` and the cycle error (sections "A todo in full" and "Dependencies").
When todos moves to `descends:`, update that page in the same change: every `deps:` example and mention becomes
`descends:`, and the prose follows the `lachlanify` skill. Check with `rg -n 'deps' site/content/packages/todos.typ`
(only intended mentions remain) and `cd site && rheo compile . --html`.

## Decisions already made (do not re-derive)

- **`#todo` passes `descends:` through to `#idea`.** Core then stores and validates it (one name or an
  array). `#todo(deps: …)` panics: `@rookery/todos: #todo's \`deps:\` is now \`descends:\``.
- **Blocking semantics are unchanged**, only the source moves. A todo is blocked while any `descends:`
  target that is an existing, open todo is open. A target that is a plain idea, or does not exist, never
  blocks (missing targets were already tolerated as "ghosts"). Cycle panics keep their current
  `dependency cycle` message in todos' own walks. Core also panics on a `descends` cycle, so either
  message may fire first; the panic tests accept the core one too.
- **Source of edges:** graph rows take their edges from the idea row's `descends` field (exported by core's
  `ideas()`), not from the `todo-deps` tag. `DEPS-KEY`, `deps-of` and the `todo-deps` tag go away.
  `#window(tagged: "todo-deps")` therefore stops matching, which is intended. Rename the graph row field
  `deps` to `descends`, everywhere it is read: `graph.typ`, `table.typ` `_deps-order`, `deck.typ`,
  `views.typ`, `fields.typ` (`todo-blocked-by`, `todo-dep-binds`), the `.marrow.typ` `row.insert("deps", …)`,
  and any JS that reads that key. `todos/0.2.0/src/layout.js` has a local `deps` map over `edges` (`e.from`,
  `e.to`). That is a variable name, not the key, so check whether it reads the row key before renaming.
  Internal helper names may keep `deps` where they are private, but nothing user-visible says `deps`.
- **Prose:** the readme's "Todos are networked **purely** through `deps:`" and every `deps:` example
  become `descends:`, explaining it as "comes after, and waits on". Add one sentence saying `from:`
  (lineage) is also accepted on `#todo`, passed to core, and never blocks.

## Facts (verified at filing, in /home/lox/code/_tangled/fcl.ohrg.org/rookery)

- `#todo`'s argument: `rg -nF '  deps: (),' todos/0.2.0/src/todo.typ` (~line 130). It forwards `..args` to
  core's `#idea`, so `#todo(from: …)` already works.
- Tag: `rg -nF 'DEPS-KEY' todos/0.2.0/src` (`tags.typ` ~80, 204, and `deps-of` ~239).
- Graph: `rg -n 'deps' todos/0.2.0/src/graph.typ`: row build `deps: deps-of(tags)` (~43), adjacency (~79),
  `find-cycle` with "Todos are networked purely through `deps:`" (~157), `is-blocked` (~173).
- Tests: `todos/0.2.0/test/units.typ` (~47 `deps` hits: tags ~35-66, `deps-of` ~98, find-cycle ~170-216,
  blockers/layers ~250-318, `_deps-order` ~366-404, slip keys ~418-446, edges ~465-500),
  `test/panics.sh` with `panic-deps-order-cycle.typ` and `panic-layer-cycle.typ`, and `test/*.mjs`.
  `todos/0.2.0/Justfile` has `test:`, `test-js:` and `check:`.
- Other users of `deps:` in rookery: `rg -n 'deps:' todos/0.2.0/demo slipshow/0.2.0/examples/dag cfps/0.2.0/src`
  (the todos demo about 7, slipshow's DAG corpus 10, cfps a comment saying it deliberately takes no deps).
  `slipshow/0.2.0/examples/dag/check.sh` checks the DAG example.

## Steps

1. `#todo`: drop `deps:`, add the panic, and let `descends:` flow to `#idea`.
2. Remove the `todo-deps` tag and switch every graph, table, deck, view, field and marrow reader to the
   rows' `descends`, renaming the row field.
3. Migrate the tests (rename `deps` to `descends`, and build fixtures with `#todo(descends: …)`), the
   demo, slipshow's DAG corpus, the cfps comment and the readme.
4. Add a panic test for `#todo(deps: …)` (message contains `is now`).

## Non-goals

- No change to core (the depended-on bird does that).
- No new version directories or pin changes.
- No migration outside this repo (waterline and rookery.ohrg.org are the operator's).

## VERIFY

1. In `todos/0.2.0`: `just test` and `just test-js` exit 0.
2. In `slipshow/0.2.0/examples/dag`: `sh check.sh` exits 0.
3. `rg -n 'deps:|todo-deps|DEPS-KEY' todos/0.2.0 slipshow/0.2.0/examples/dag` finds only the panic message
   and its test.
4. From the rookery root: `just check-versions` exits 0.