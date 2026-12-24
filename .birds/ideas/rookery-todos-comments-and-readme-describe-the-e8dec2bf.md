---
id: rookery-todos-comments-and-readme-describe-the-e8dec2bf
short-id: e8
title: Todos comments and readme describe the present
created-at: 2026-12-24T10:45:16+01:00
priority: 0
labels:
- feat-idea-kinds
- austringer
deps:
- blocked-by:rookery-todo-to-jscalendar-task-0422d6d7
closed: true
closed-at: 2026-12-24T10:51:49+01:00
---
## Goal

`@rookery/todos`' comments and readme describe the package as it stands, per CLAUDE.md "Comment style", and its readme names the dependency versions it actually requires.

Paths are relative to the project root. Read CLAUDE.md "Comment style" first.

## Facts

- `todos/0.2.2/src/todo.typ`, `rg -n 'is gone' todos/0.2.2/src/todo.typ` (~line 138): "The old dependency argument is gone; `descends:` …" — history. Read the surrounding comment block around `let mint = dated(idea)` for other past-tense or "used to" framing.
- `todos/0.2.2/typst.toml` comment lines ~11-20 about `min_version`: narrate rheo releases ("0.6.1 is where rheo learned…", "raises it again"). Keep the present fact: which rheo floor is declared and the one feature that needs it (`[tool.rheo.source.html]`, namespace resolution).
- `todos/0.2.2/readme.md` ~line 1014: "`@rookery/core` 0.2.0 and `@rookery/timeline` 0.2.0. Both are hard imports." The manifest's `[tool.rookery.requires]` now says core `>=0.2.1`; read it for timeline's range too.

## Steps

1. Rewrite history-framed comments in `todo.typ` as present-tense statements of what the code does and why. Comments only.
2. Trim the `typst.toml` comment to the present-tense floor and the reason for it.
3. Make the readme's dependency line match `[tool.rookery.requires]` (state the ranges, or the pinned versions in `src/`).
4. Apply the same present-tense rewrite to version-history comments in `src/tags.typ`, `src/lib.typ` and `test/units.typ`: `rg -n "RE-SOURCED|0\.6\.0|arrived at" todos/0.2.2/src todos/0.2.2/test/units.typ` lists them.
5. Do not touch the readme's changelog-style version sections (e.g. "## 0.2.0 — …"); those are history by design.

## Touches

Touches: todos/0.2.2/src/todo.typ, todos/0.2.2/src/tags.typ, todos/0.2.2/src/lib.typ, todos/0.2.2/test/units.typ, todos/0.2.2/typst.toml, todos/0.2.2/readme.md

## Verify

1. `cd todos/0.2.2 && just test` passes.
2. `just check-versions` passes at the root.
3. `rg -n 'is gone|learned to|RE-SOURCED|arrived at' todos/0.2.2/src todos/0.2.2/test/units.typ todos/0.2.2/typst.toml` prints nothing.