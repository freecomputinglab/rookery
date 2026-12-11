---
id: rookery-docs-todos-6c092eee
short-id: 6c0
title: 'docs: todos'
created-at: 2026-12-11T11:11:50+01:00
priority: 3
labels:
- site-package-docs
deps:
- blocked-by:rookery-site-on-tangled-0-2-0-08ebe158
closed: true
closed-at: 2026-12-11T11:43:26+01:00
---
# Documents `@rookery/todos` fully on the docs site

The docs site's page for `@rookery/todos` (`site/content/packages/todos.typ`, in `/home/lox/code/_tangled/fcl.ohrg.org/rookery`)
shows only a first example. The package's own readme (`todos/0.2.0/readme.md`) and `src/lib.typ` document much more surface,
and a reader of the site can't find it. Rookery restarted at 0.2.0, so the site is the place where the 0.2.0 surface
is explained.

## Goal

The page explains everything a user of `@rookery/todos` can call or configure, as the site's own prose with runnable
examples, and the site builds.

## Decisions already made — do not re-derive

- **Load the `lachlanify` skill and write every sentence of prose in that voice.** Keep to the site's register:
  short declarative sentences, second person where the page already addresses the reader, and present tense.
  Explain why before how where the readme does. Don't paste the readme: rewrite it for the page.
- Imports in examples are `@rookery/<pkg>:0.2.0` and `@rookery/core:0.2.0`. Copy the import shape the page already
  uses.
- Structure: the page keeps its single opening `#idea(<rookery-…>, tag: "package", …)[…]` (an earlier bird changes
  the tag from `alpha-package` to `package`). Add `== ` sections inside it, as the existing `== ` sections do. Order
  them from the common case to the edge cases.
- Every code block must compile as written, against this checkout. Build the site to prove it (Verify).
- A parameter list may be a Typst table if the page needs one. Check whether `site/content/reference.typ` already
  has a table idiom (`rg -n 'table\(' site/content/reference.typ`) and copy it rather than inventing one.
- Internal helpers that the readme doesn't present as public stay undocumented.

## Before this

The bird "site on tangled 0.2.0" (`rookery-site-on-tangled-0-2-0-08ebe158`) must have landed, since it rewrites
line 6 of every package page. `bd status rookery-site-on-tangled-0-2-0-08ebe158` should print `retired`.

## What to add

Read `todos/0.2.0/readme.md` (about 1000 lines) and `todos/0.2.0/src/lib.typ`. The page covers `todo`,
`todos-ready`, `todo-graph-view` and "Grouping todos into an epic". Add sections for:

1. **`#todo` in full**: `status:`, `active:`, `tags:`, `metadata:`, `timeline:`, closing (`done`) and in-progress
   todos, and the dates log.
2. **Dependencies**: `blocked by`, `blockers-of`, `is-ready`, `is-blocked`, and the build error on a cycle.
3. **The views**: `todos-list` (`filter:`, `limit:`, `match:`, `tags:`, `windows:`), `todos-blocked`,
   `todos-stale`, `todos-stats`.
4. **`#todos-search`**: `placeholder:`, `sync:`.
5. **`#todo-table`**: its parameters, including `bands:`, `badge-pills:`, `facets:`, `hoist:`, `show-countdown:`,
   `sync:` and the heat ramp. Take the full list from the readme.
6. **`#todo-slipshow`** and `todo-slip-keys`.
7. **`todos-validate`**, and the JSON export.
8. **The `window` skin override**, and the tag readers (`priority-of`, `status-of`, `deps-of` and the rest) as a
   short table.
9. **Styling**.

Also fold the readme's changelog: the heading `## 0.1.0 — a todo's dates are one log` (anchor
`## 0.1.0 — a todo`). Retitle it under `## 0.2.0`, and merge it into any existing `## 0.2.0` section, keeping the
content.

## Not this bird

- Other packages' pages, `site/content/packages/index.typ`, and the core reference (`reference.typ`).
- Changing any package's source code. If the readme and `src/` disagree, document `src/` and report the
  disagreement.

## Verify

```sh
cd site && rheo compile . --html          # succeeds, no errors
rg -n '^## 0\.1' todos/0.2.0/readme.md        # no hits
for f in todos-list todos-blocked todos-stale todos-stats todos-search todo-table todo-slipshow todos-validate; do rg -q -F "$f" site/content/packages/todos.typ || echo "missing $f"; done   # prints nothing
```

Then open `site/build/html/packages/todos.html` and check that each new section renders, with examples
showing as code blocks.

Touches: site/content/packages/todos.typ, todos/0.2.0/readme.md