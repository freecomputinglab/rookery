---
id: rookery-steps-a-slip-by-heading-a22eced6
short-id: a22
title: Steps a slip by heading
priority: 3
labels:
- feat-slipshow-steps
deps:
- blocked-by:rookery-renames-slip-lines-to-steps-929a1004
closed: true
---
**`#slip(steps: heading.where(level: 3))[..]` splits a slip's body at every level-3 heading instead of at paragraph breaks: each matching heading starts a new step, and everything up to the next matching heading stays in that step. `steps: true` keeps today's behaviour exactly. `slip-rows` gains the matching `separator:` parameter.**

Touches: slipshow/0.1.1/src/lines.typ, slipshow/0.1.1/src/slip.typ, slipshow/0.1.1/test/units.typ, slipshow/0.1.1/test/panics.sh, slipshow/0.1.1/test/panic-steps-type.typ, slipshow/0.1.1/test/panic-steps-selector.typ, slipshow/0.1.1/readme.md

All paths are relative to the flight root. `slipshow/0.1.1` is unreleased: edit in place, do not bump.

**Precondition:** the bird this one depends on has already renamed `lines:` to `steps:`, the `slip-line` tag to `slip-step`, and row ids to `<id>-step-<n>`. If `rg -n -F '#let slip(steps: false' slipshow/0.1.1/src` finds nothing, stop and report: the rename has not landed in this flight.

## Why

The motivating body, from a talk deck:

```typst
#slip(steps: heading.where(level: 3))[
  === What is code?
  === What is literature?
  === From code without comment to literate programming
]
```

Today that is ONE step. `slip-rows` splits only at `parbreak` and list items, and three headings separated by single newlines contain no `parbreak`: measured at filing, the body's children are `space, heading, space, heading, space, heading, space`, and `slip-rows` returns 1 row. A single source newline becomes a plain `space`, indistinguishable from the space around inline content, so "split at every newline" is not implementable. The operator chose paragraph breaks as the default and a heading selector for anything finer.

## Design (decided; do not reopen)

- `steps:` takes `false` (default, one slip), `true` (today's split), or a **selector of the exact form `heading.where(level: N)` or `heading.where(depth: N)`**. Anything else panics, with a message containing `steps`.
- `slip-rows(body, separator: auto)`: `auto` is today's behaviour, unchanged. A selector switches to heading mode.
- Heading mode: walk the body's children (`body.children` if `body.func() == [].func()`, else `(body,)`). A child matches when `child.func() == heading` and its effective level equals N. Each match **starts** a new row and is the first child of that row. Every other child, `parbreak`, list and equation included, joins the current row unsplit. Content before the first match is a row of its own **only if it is not blank** (use the existing `_blank` helper in `lines.typ`). A row is `children.join()`.
- Heading mode does **not** apply the lone-equation `\` split or the list-item split. A lone equation under a heading selector is one row.
- **Effective level:** a markup heading (`=== x`) carries a `depth` field and no `level`, while the spec a caller writes (`heading.where(level: 3)`) names `level`. Read both sides the way `@rookery/core` does in `core/0.1.1/src/ideate.typ` (anchor `#let _level-of(h)`, one hit): `h.at("level", default: h.at("depth", default: 1))`.
- **Reading N off the selector:** Typst cannot test a content value against a selector directly, so copy the approach of `_sel-level` in `core/0.1.1/src/ideate.typ` (anchor `#let _sel-level(sel)`, one hit): match `repr(sel)` against `regex("^heading\.where\((level|depth): (\d+)\)$")` and take capture 2 as an int, panicking otherwise. These helpers are private to core and a package cannot import another package's internal file, so **copy** them into `lines.typ` as `_level-of` and `_sel-level`, with a one-line comment naming `core/0.1.1/src/ideate.typ` as the source. The panic message must start `@rookery/slipshow: ` and name `steps`.

## Sites (anchors run at filing, before the rename bird; that bird does not touch these anchors)

- `slipshow/0.1.1/src/lines.typ`, function `slip-rows` — anchor `#let slip-rows(body)` (line 42, one hit). It starts with the lone-equation early return (`let eq = _lone-equation(body)`), then the parbreak/list walk. `_blank` is defined above it at anchor `#let _blank(c)`.
- `slipshow/0.1.1/src/slip.typ`, function `slip` — after the rename it begins `#let slip(steps: false`. It asserts `type(steps) == bool`, returns `_slip-one(..)` when `not steps`, and later calls `slip-rows(pos.last())` (anchor `slip-rows(pos.last())`, one hit).
- `slipshow/0.1.1/test/units.typ` — the existing block after the comment anchor `paragraph breaks and list items, numbering` (one hit) asserts `slip-rows` counts; add the new cases right after that block.
- `slipshow/0.1.1/readme.md` — the section headed `` ### `steps: true` `` after the rename (before it: `` ### `lines: true` — a slip a row at a time ``), and the options-table row for `steps`.

## Steps

1. In `lines.typ`, copy `_level-of` and `_sel-level` as described, and change the signature to `#let slip-rows(body, separator: auto)`. When `separator == auto`, run the existing body unchanged. Otherwise call `_sel-level(separator)` (this validates it) and run the heading-mode walk above.
2. In `slip.typ`, widen the type assert so it accepts `type(steps) == bool or type(steps) == selector` (message: `` `steps` must be a bool or a heading selector ``); keep the early return for `steps == false`; and call `slip-rows(pos.last(), separator: if steps == true { auto } else { steps })`. Update the comment above `slip` to name the selector form.
3. Add to `test/units.typ`, after the existing `slip-rows` block (leave that block untouched, so it keeps proving `separator: auto` is unchanged):
   ```typst
   // `slip-rows(separator: heading.where(..))` starts a row at each matching
   // heading; content before the first is a row when not blank.
   #context {
     let h3 = heading.where(level: 3)
     assert.eq(slip-rows(separator: h3)[
       === What is code?
       === What is literature?
       === From code to literate programming
     ].len(), 3)
     assert.eq(slip-rows(separator: h3)[
       Lead.

       === A
       one

       two
       === B
       == Not a step
       three
     ].len(), 3)
     assert.eq(slip-rows(separator: heading.where(depth: 2))[
       == x
       == y
     ].len(), 2)
   }

   // A heading-stepped slip in `slips:` is one entry per step.
   #let stepped = resolve-slips(slips: (slip("s", steps: heading.where(level: 3))[
     === a
     === b
   ],))
   #assert.eq(stepped.len(), 2)
   #assert.eq(stepped.at(1).tags.at("slip-step"), 2)
   ```
   `resolve-slips` and `slip` are already imported by `units.typ` (the existing `multi-entries` test uses both).
4. Add `test/panic-steps-selector.typ`:
   ```typst
   #import "/src/lib.typ": slip
   #slip(steps: figure.where(kind: image))[a]
   ```
   and `expect_panic test/panic-steps-selector.typ "steps"` in `panics.sh`. Update `panic-steps-type.typ` only if its expected message substring no longer matches.
5. Readme: change the options-table type for `steps` to `bool` or selector, and add a short subsection under the `steps: true` section, "Steps by heading", with the motivating example above and the rules from Design (each matching heading starts a step; content before the first is its own step when not blank; no equation or list splitting in this mode; only `heading.where(level|depth: N)` is accepted). Document `slip-rows(body, separator: auto)` where the readme lists `slip-rows`.

## Non-goals

- Do not accept bare element functions (`heading`, `figure`), `.or(..)` selectors, or selectors with extra fields. They panic.
- Do not change the default (`steps: true`) split in any way.
- Do not try to split at single newlines.
- Do not touch ids, tags or CSS. The rename bird already handled them.
- Do not import anything new from `@rookery/core`. Copy the two helpers.

## VERIFY

Run from the flight root.

1. `cd slipshow/0.1.1 && just test` prints `units OK` (it includes the new `slip-rows` cases and the selector panic).
2. `cd slipshow/0.1.1 && just check` still passes (`steps: true` demo unchanged).
3. `rg -n -F 'separator: auto' slipshow/0.1.1/src/lines.typ slipshow/0.1.1/readme.md` prints a hit in each file.