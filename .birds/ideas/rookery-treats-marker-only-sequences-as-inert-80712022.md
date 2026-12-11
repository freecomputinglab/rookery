---
id: rookery-treats-marker-only-sequences-as-inert-80712022
short-id: '80'
title: Treats marker-only sequences as inert in ideate
priority: 3
labels:
- fix-ideate-inert-sequence
deps: []
closed: true
---
## Problem

`#ideate` in heading mode panics with

> @rookery/core: this note has no name, no title, and a body that yields no readable text, so no id can be derived for it.

when the content above the first separating heading is a single call to a user function that emits only invisible markers. The real case is waterline's `#slide(title: [..], inline: false)[]` placed above a chapter's first `==`: the call returns ONE child that is a *sequence* of `metadata(..) <paper-slide>` plus a `context` block. That preamble group is minted as a note, and the note has no name, no title and no text.

The group should be emitted bare, exactly as a group holding a top-level `metadata` or `context` already is.

## Cause (verified with a probe compile)

`_inert` in `core/0.1.1/src/ideate.typ` tests only the child's own func: `context` or `metadata`. A child whose func is `sequence` (`[].func()`) is not inert even when every one of its children is blank or inert. So `_no-content(group)` returns false and the emit loop mints the group.

## Locate

- `rg -n '#let _inert\(c\)' core/0.1.1` — one hit, `core/0.1.1/src/ideate.typ` line ~264, the `_inert` helper right after the "FACT 5" banner comment.
- `rg -n '_no-content\(\(metadata\(1\), parbreak' core/0.1.1` — one hit, `core/0.1.1/test/units.typ` line ~744, in the section headed `// ---- #ideate's three pure predicates`.

Do NOT touch `core/0.1.0/` — it is the previous release and has an identical copy of both lines.

## Steps

1. In `_inert`, also return true when `c.func() == [].func()` (a sequence) and every element of `c.children` is `_blank` or `_inert` (recursive). `_blank` is defined above `_inert` in the same file, so it is in scope. Keep the comment terse: one or two lines saying a sequence of blanks and markers (what a user function emitting only metadata returns) is inert too.
2. In `core/0.1.1/test/units.typ`, after the existing `_inert`/`_no-content` asserts, add:
   - `#assert(_inert({ [#metadata(1) <x>]; context none }))`
   - `#assert(not _inert([#metadata(1) word]))`
   - `#assert(_no-content(({ [#metadata(1) <x>]; context none }, parbreak())))`

## Non-goals

- Do not change `_blank`, the emit-loop order, or `#idea`'s panic.
- Do not drop the group: inert groups are emitted bare, never discarded (the marker must survive so waterline's `_records` walk finds the slide).
- Do not edit `core/0.1.0/` or any other package.

## VERIFY

- `cd core/0.1.1 && just test` prints `units OK`.
- Human follow-up, outside the flight: waterline resolves `@rookery` from this checkout's `dev` branch (`rookery/rheo.toml` local path), so after landing and moving `dev`, a `#slide(title: [T], inline: false)[]` above the first `==` of a `paper-as-idea.with(separator: heading.where(level: 2))` page builds with `just build` in waterline.

Touches: core/0.1.1/src/ideate.typ, core/0.1.1/test/units.typ