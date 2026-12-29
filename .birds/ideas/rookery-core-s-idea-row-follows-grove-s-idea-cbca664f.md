---
id: rookery-core-s-idea-row-follows-grove-s-idea-cbca664f
short-id: cbc
title: Core's idea row follows grove's idea type
created-at: 2026-12-29T18:36:56+01:00
priority: 3
labels:
- feat-groves
- human
deps: []
closed: false
---
Grove settled the idea type that rookery implements (`grove#grove-the-idea-type-grove-defines-d5c8d4e0`, decision section, 2026-12-29). Core's `ideas()` row and `packages/core/schema.json` are a projection of it and differ in several places. This bird brings them in line. It is a breaking change to the row shape (a minor bump of core), so the choices below go to the operator before code.

## Solution

`ideas()` rows and `packages/core/schema.json` project grove's idea type: `id`, `title`, `created`, `body`, `tags` and edges, plus whatever stays rookery-only.

## Method

The differences (check each against the code; `packages/core/src/data.typ` builds the row, `rg -n 'body' packages/core/src/data.typ` finds the body projection around line 218):

1. **`name` → `id`.** The row's `name` is grove's `id`. Rename it, or keep `name` and add `id`. Validate note names against grove's grammar `[A-Za-z0-9][A-Za-z0-9._-]*`, not ending in `.`, in `#idea`, with an `@rookery/core:` panic. Nothing validates them today.
2. **`body`.** Grove's `body` is `(format: "typst", source: <source text>)`, not the plain-text projection `ideas()` hands out today. Decide whether the row carries both (the projection is what search and previews use) and under which names, and update `schema.json`'s description, which says "Typst markup source".
3. **`created`.** Grove's `created` is always a full datetime. A date-only `created:` projects to midnight. Decide whether the row changes type or only the grove projection does.
4. **`data`, `kinds`.** In grove these are tags: a kind's `data` is the value of its kind's tag (`course: (code: .., meetings: ..)`), and `kinds` are tags already. Decide whether the row drops them or keeps them as rookery-only conveniences beside `tags`.
5. **`href`** stays rookery-only and is never queryable.
6. **Edges.** `from`/`descends` and the references found in the body are grove edges, with no kind. The row needs them only if a consumer queries edges. Check whether `grove#grove-grove-parameters-environment-and-626c234e` (relational context) needs them.

**Not in scope:** grove's evaluator, boundary policies.

**Done when:** each difference is decided, `schema.json` and `ideas()` match, `just validate-schemas` and `cd packages/core && just test` pass, and the packages that read rows (`search`, `todos`, `cfps`) still build.