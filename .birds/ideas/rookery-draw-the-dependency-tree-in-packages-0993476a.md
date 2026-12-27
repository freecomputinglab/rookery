---
id: rookery-draw-the-dependency-tree-in-packages-0993476a
short-id: '099'
title: Draw the dependency tree in packages/readme.md
created-at: 2026-12-27T10:50:53+01:00
priority: 2
labels:
- doc-packages-readme
deps: []
closed: true
closed-at: 2026-12-27T10:53:07+01:00
---
Adds `packages/readme.md`: a short page that says what each `@rookery` package is for and shows the dependency graph as a tree rooted at `core`. A reader browsing `packages/` on Tangled today sees ten bare directories and has to open manifests to learn how they relate.

All paths are relative to the repo root. `packages/readme.md` does not exist yet (`ls packages` shows only package directories).

## The graph (verified at filing from each newest manifest's `[tool.rookery.requires]`)

```
core      -> nothing
search    -> core
bibtex    -> core
slipshow  -> core
timeline  -> core
pinboard  -> core
events    -> core
todos     -> core, timeline, search, slipshow
cfps      -> core, timeline, todos
courses   -> core, events
```

Re-derive it before writing, because packages may have changed since filing:

```
for m in packages/*/typst.toml packages/*/*/typst.toml; do [ -f "$m" ] && echo "$m: $(sed -n '/\[tool.rookery.requires\]/,/^\[/p' "$m" | grep ' = ' | cut -d' ' -f1 | tr '\n' ' ')"; done
```

(The layout may be either `packages/<pkg>/typst.toml` or `packages/<pkg>/<version>/typst.toml`; when several versions exist, use the newest per package.) If the result differs from the table above, write the readme from what the command prints and say so in the report.

## Steps

1. Create `packages/readme.md` with:
   - A title, `# @rookery packages`, and one sentence saying each directory here is one Typst package in the `@rookery` namespace, all built on `core`.
   - A `## Dependencies` section with a tree in a fenced ```text block, rooted at `core`. Every package appears under each package it imports. A package with several parents (todos, cfps, courses) appears once in full under its FIRST parent in the order `timeline`, `search`, `slipshow`, `todos`, `events`, with its other parents noted inline. Shape (adjust if the graph changed):
     ```text
     core
     ├── bibtex
     ├── events
     │   └── courses
     ├── pinboard
     ├── search
     ├── slipshow
     └── timeline
         └── todos        (also imports search, slipshow)
             └── cfps     (also imports timeline)
     ```
     Every package imports `core` directly. Say this in one sentence under the tree, so readers don't take the tree as the only edges.
   - A `## Packages` section: one line per package (alphabetical) with its directory name as a relative link (`[core](core/)`) and its one-sentence purpose. Take each purpose from the `description = "..."` field of that package's `typst.toml` (shortened if long), not invented.
   - One closing sentence saying that the edges are declared in each package's `typst.toml` under `[tool.rookery.requires]` and enforced by `just check-versions`.
2. Write the readme without version numbers or version directories, so it stays true when versions change.

## Non-goals

- Do not edit `CLAUDE.md` (it carries its own copy of the graph), any `typst.toml`, or any package's own readme.
- Do not add a script that generates or checks the readme.

## VERIFY

1. `test -f packages/readme.md`.
2. Every package directory under `packages/` is named in the readme: `for p in $(ls -d packages/*/ | xargs -n1 basename); do grep -q "\[$p\](" packages/readme.md || echo "missing $p"; done` prints nothing (the `courses/import` Rust workspace is not a package, and `readme.md` itself is not a directory).
3. `rg -n '[0-9]+\.[0-9]+\.[0-9]+' packages/readme.md` prints nothing.
4. `just check-versions` still passes.

Touches: packages/readme.md