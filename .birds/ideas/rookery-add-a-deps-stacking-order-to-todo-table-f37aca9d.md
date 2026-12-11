---
id: rookery-add-a-deps-stacking-order-to-todo-table-f37aca9d
short-id: f3
title: Add a deps stacking order to todo-table
priority: 3
labels:
- feat-todo-table-deps-order
deps: []
closed: true
---
Touches: todos/0.1.1/src/table.typ, todos/0.1.1/src/todos.css, todos/0.1.1/test/units.typ, todos/0.1.1/test/panics.sh, todos/0.1.1/test/panic-deps-order-cycle.typ, todos/0.1.1/readme.md

## Why

`#todo-table` (in `@rookery/todos`) shows one flat list. Its `order:` argument
takes `"urgency"` (the default: bands rows by countdown and priority),
`"newest"` and `"soonest"`. Dependencies appear only as a badge and a state
facet. A project's birds homepage wants a list that *reads* as a dependency
tree: each todo followed by the todos waiting on it, so you can see what a
piece of work unlocks.

Add a fourth value, `order: "deps"`. Edit the package **in place at
`todos/0.1.1/`**: do not run `just bump` or create a `0.1.2` directory. The
operator decided this, because everything that consumes the package pins 0.1.1
and resolves it from the `dev` branch.

## The behaviour, exactly

Work on the **final** row set: the rows left after every existing filter
(`filter`, `tag-filter`, `overdue`, `bands`), i.e. the array `todo-table`
hands to `panel(rows: ...)`.

1. **Edges.** Todo B is *stacked under* todo A when A is one of B's `deps`
   and both A and B are in the final row set. A dep that names a closed todo,
   a todo filtered out, or a name with no todo is ignored for stacking.
2. **Roots.** A root is a row that has no dep inside the final row set.
3. **Derived priority.** For every row, `stack-priority` = the maximum
   `priority` (an int on the record, 0 when absent; **higher is more
   important**) over the row itself and everything stacked under it,
   transitively.
4. **Order.** Roots are sorted by `(-stack-priority, name)`. Emit a row, then
   recursively its children, sorted the same way (`(-stack-priority, name)`).
   This is a true preorder: a row's whole subtree comes before its next
   sibling. **Note:** the existing `dfs-of` in `src/graph.typ` is NOT a
   preorder (it numbers all siblings before their descendants) and records no
   depth, so do not reuse it. Write a new private helper instead.
5. **A todo with two or more parents appears once**, under the parent visited
   first in this preorder, at that parent's depth + 1. Keep a `seen` set.
6. **Depth.** Roots are depth 0. Each stacked child is its parent's depth + 1.
7. **Cycles.** If the final row set contains a dependency cycle, panic. Reuse
   `assert-acyclic(graph)` from `src/graph.typ` (anchor below), passing a
   graph built with `todo-graph(rows: <final rows>)`, so the message is the
   existing one, which starts with `dependency cycle`.
8. **Each row's badge still shows its own priority**, never `stack-priority`.

`hoist:` and `bands:` group rows into bands under `"urgency"`. Under `"deps"`,
ignore `hoist` for ordering. `bands:` still filters, as it does today.

## Where it goes

All paths are relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Line
numbers are from the time of filing and only hints.

- **The `order` assert.** In `todo-table`, find
  `rg -n -F 'order in ("urgency", "newest", "soonest"),' todos/` (one hit,
  `src/table.typ` ~377, the first `assert(` in the body). Add `"deps"` to the
  tuple, and extend the `message:` string to describe `"deps"` (stacked under
  what they wait on, most urgent stack first).
- **The `order:` doc comment.** Find `rg -n -F 'order: "urgency",' todos/`
  (one hit, the parameter default ~279). The comment block directly above it
  lists the three values. Add a paragraph for `"deps"` in the same register.
- **The sort key.** Find `rg -n -F 'sort-key: if order == "urgency" {' todos/`
  (one hit, ~475, inside the `.map(...)` that builds `let rows = ranked`). Do
  not change that map. After the chain of `.filter(...)` calls that ends that
  `rows` binding (the last one is
  `.filter(r => bands == auto or r.band in bands)`), add a step that runs only
  when `order == "deps"`. It computes the preorder above and overwrites each
  row's `sort-key` with its zero-padded preorder index (e.g.
  `str(i)` padded to 5 digits, so string order equals numeric order). It also
  adds a `depth` field, an `int`. The panel sorts by `sort: "sort-key"`
  (anchor `descending: order == "newest",`, ~694), and `descending` is false
  for `"deps"`, so the preorder survives. The panel's JS (`panel.js` in
  `@rookery/search`) only hides rows and re-appends them in their original
  order, so it does not undo this.
- **The indent.** Find `rg -n -F 'row-class: r => (' todos/` (one hit, ~699,
  in the `panel(...)` call). When `order == "deps"`, append the class
  `"todo-depth-" + str(calc.min(r.depth, 6))` to the returned tuple. Do not add
  it for other orders.
- **CSS.** In `todos/0.1.1/src/todos.css`, add at the end: for
  `.todo-depth-1` through `.todo-depth-6`, a left padding of `1.25em` times
  the depth, plus a thin left border on depth 1 and above, using an existing
  colour custom property from that file rather than a literal colour.
- **Graph helpers.** `#let todo-graph(rows: none)` (`src/graph.typ` ~73)
  returns `(nodes: name -> row, edges: ((from, to), ..), unresolved: ..)`.
  The edge direction is **from = the blocked todo, to = its blocker**.
  `#let assert-acyclic` is at ~152. Each record's `deps` is already an array
  of normalized name strings, matched against `name`.

## Tests

- **`todos/0.1.1/test/units.typ`.** Add a section after the one headed
  `// ---- dfs-of — the deck` (anchor
  `rg -n -F '// ---- dfs-of — the deck' todos/`). Expose the helper to the test
  file the way the neighbouring sections reach private helpers (copy their
  import). Assert on a hand-built row set:
  - a P0 blocker of a P4 todo sorts above an unrelated P3 root (derived
    priority);
  - a todo with two blockers appears once, at depth 1 under the first-visited
    one;
  - a three-deep chain gives depths 0, 1, 2 in preorder;
  - a dep on a name outside the row set leaves that row a root.
- **Panic case.** Create `todos/0.1.1/test/panic-deps-order-cycle.typ`, which
  calls the helper on two rows that depend on each other. Register it in
  `todos/0.1.1/test/panics.sh` beside the existing line
  `expect_panic test/panic-layer-cycle.typ "dependency cycle"` (anchor
  `rg -n -F 'expect_panic test/panic-layer-cycle.typ' todos/`), with the same
  expected text `"dependency cycle"`.

## Docs

In `todos/0.1.1/readme.md`, section `## Grouped pills: \`#todo-table\``, add a
paragraph for `order: "deps"` directly after the paragraph that starts
`` `order: "soonest"` and `order: "newest"` keep `` (anchor
`rg -n -F '`order: "soonest"` and `order: "newest"` keep' todos/`), and before
the one starting `**\`bands:\` narrows the panel`. Cover the five rules above
(stacking, derived priority, single appearance, cycle panic, hoist ignored)
and the known limitation below.

## Non-goals

- Do not make the Filter box aware of stacking. Hiding a parent while its
  children stay visible leaves them indented with no parent above them. That is
  a known limitation: document it in the readme and stop there. No JS changes.
- Do not change `"urgency"`, `"newest"` or `"soonest"` in any way.
- Do not modify `dfs-of`, `layers`, `todo-graph` or `assert-acyclic`.
- Do not cut a new package version or change any `0.1.1` pin.
- Do not touch `@rookery/search`.

## Verify

Run from `/home/lox/code/_tangled/fcl.ohrg.org/rookery/todos/0.1.1`:

1. `just test` passes. That includes the new `units.typ` asserts and the new
   panic case, which `panics.sh` reports as panicking with `dependency cycle`.
2. `just test-js` passes, which shows the JS is unchanged in behaviour.
3. `just check` passes: the package builds and the demo site compiles.
4. `rg -n -F '"deps"' src/table.typ` shows the assert tuple and the new
   branch.
5. From the repo root, `just check-versions` passes, which shows no version
   string moved.