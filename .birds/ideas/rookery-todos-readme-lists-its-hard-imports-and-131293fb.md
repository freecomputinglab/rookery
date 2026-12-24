---
id: rookery-todos-readme-lists-its-hard-imports-and-131293fb
short-id: '13'
title: Todos readme lists its hard imports and todo.typ drops history
created-at: 2026-12-24T10:52:16+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T14:37:15+01:00
---
## Goal

`@rookery/todos`' readme dependency list, one assert message, and `src/todo.typ`'s header describe the package as it stands.

Paths are relative to the project root. Read CLAUDE.md "Comment style" first.

## Facts

- `todos/0.2.2/readme.md` ~line 1015: "`@rookery/search`, optionally: …". In fact `src/table.typ` hard-imports search and `src/deck.typ` hard-imports slipshow, and `typst.toml` `[tool.rookery.requires]` lists both. Confirm with `rg -n '^#import "@rookery' todos/0.2.2/src`.
- `todos/0.2.2/src/todo.typ` ~line 141: assert message "`#todo's \`deps:\` is now \`descends:\``" narrates a rename.
- `todos/0.2.2/src/todo.typ` header (~lines 27-45): "the old form", "boundary moved" framings.

## Steps

1. Readme: list search and slipshow with the hard imports. Keep a note on `#todos-search`'s feature detection only if `src/search.typ` still feature-detects.
2. Assert message: "@rookery/todos: #todo takes no `deps:`; use `descends:`". Update any panic test expecting the old text (`rg -n 'is now' todos/0.2.2/test`).
3. Rewrite the header's history framings in the present tense. Comments only.

## Touches

Touches: todos/0.2.2/readme.md, todos/0.2.2/src/todo.typ, todos/0.2.2/test/

## Verify

1. `cd todos/0.2.2 && just test` passes.
2. `rg -n 'is now .descends|old form|boundary moved' todos/0.2.2/src` prints nothing.