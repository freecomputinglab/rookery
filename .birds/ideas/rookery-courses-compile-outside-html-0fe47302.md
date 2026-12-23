---
id: rookery-courses-compile-outside-html-0fe47302
short-id: 0fe
title: Courses compile outside HTML
created-at: 2026-12-23T19:11:52+01:00
priority: 2
labels:
- feat-courses
- austringer
deps: []
closed: true
closed-at: 2026-12-23T19:12:57+01:00
---
## Goal

`@rookery/courses` compiles when the target is not HTML. Today `courses/0.1.0/src/view.typ` (lines 10–89) and `courses/0.1.0/src/table.typ` (from line 25) call `html.elem` unconditionally, so any compile without `--features html` fails with `unknown variable: html`. The visible symptom: `rheo lsp` proxies tinymist, which checks pages as paged output, and reports that error in `view.typ` on every page that renders a course (reproduced in `example/` and in a project with 222 course pages). `rheo compile --html` is unaffected.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Pure-Typst package: no build step; editing `src/` takes effect directly.

## Pattern to copy

Core guards every `html.elem` behind a target check and falls back to plain content: see `core/0.2.1/src/idea.typ:557` (`if target() == "html" { html.elem(..) } else { .. }`) and `core/0.2.1/src/base.typ:21` (`_target()`, which prefers rheo's injected target over `std.target()`). `target()` needs `context`.

## Steps

1. In `view.typ`, add one private helper (e.g. `_el(tag, attrs: (:), body)`) that returns `html.elem(tag, attrs: attrs, body)` when the target is html and a plain-content equivalent otherwise: `div`/`p` → `block(body)`, `li` → `body` inside a `list`/`enum` built by the caller, `table`/`tr`/`td`/`th` → a Typst `table`, `dl` → `terms`, `strong` → `strong(body)`. Keep the fallback simple — paged output only needs to compile and be readable, not styled. Route every `html.elem` in `view.typ` through it.
2. Do the same in `table.typ` for `courses-table` (the `tr`/`td` rows and their wrapper) — read the whole file first; a Typst `table(columns: N, ..cells)` is the paged fallback.
3. Keep the HTML output byte-identical: `just test` (which compiles with `--features html` and runs `test/check.sh`) must still pass unchanged.
4. Add a paged compile to `courses/0.1.0/Justfile`'s `test` recipe: `typst compile --root . test/view.typ test/build/view.pdf` (no `--features html`), and the same for `test/sections.typ` if it renders a table. Read the Justfile first and follow its comment style (one header comment, describe the present).

## Touches

Touches: courses/0.1.0/src/view.typ, courses/0.1.0/src/table.typ, courses/0.1.0/Justfile

## Done when

- `cd courses/0.1.0 && just test` passes, including the new paged compile.
- `cd example && rheo compile . --html` still succeeds.
- `typst compile --root courses/0.1.0 courses/0.1.0/test/view.typ /tmp/v.pdf` exits 0 with no `unknown variable: html`.