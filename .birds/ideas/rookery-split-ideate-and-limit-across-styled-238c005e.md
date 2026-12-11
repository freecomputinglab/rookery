---
id: rookery-split-ideate-and-limit-across-styled-238c005e
short-id: '238'
title: Split ideate and limit across styled scopes
priority: 3
labels:
- fix-styled-scopes
deps: []
closed: true
closed-at: 2026-11-22T10:23:42+01:00
---
## Problem

A `#set` or `#show` rule written in markup wraps EVERYTHING AFTER IT, up to the end of the enclosing block, in ONE `styled` node (fields `child` and `styles`). Two rookery functions split content by walking top-level children, and both look past that wrapper wrongly. A third problem comes from `#let`/`#import`.

Measured on typst 0.15.1:

1. **`#ideate` silently merges sections.** With `#show: ideate.with(separator: heading.where(level: 2))` and the body
   ```typst
   == One
   alpha

   #set text(red)

   beta

   == Two
   gamma
   ```
   only ONE idea is minted (`one-alpha-…`). `== Two` sits inside the `styled` child, so the loop over `body.children` never sees it as a separator. A `#show` rule mid-document does the same. In paragraph mode the same body panics.
2. **`#ideate` panics on a rule-only preamble.** A document whose top, before the first `==`, holds only `#let x = [DEF]` (or `#import …`, `#set …`, `#show …`) panics with `this note has no name, no title, and a body that yields no readable text`. Cause, measured for `#let`: the body's children are `sequence, parbreak, heading, …`. The leading child is an EMPTY `sequence` (what `#let` leaves), and `_blank` (ideate.typ) does not treat an empty sequence as blank, so the preamble group is minted as a note with nothing in it. For `#set`/`#show` at the top, the preamble is the styled node itself.
3. **`limit:` is ignored after a rule.** `_blocks` (pure.typ) begins with `while repr(body.func()) == "styled" { body = body.child }`. That unwrap also DISCARDS the styles. A body that begins with `#set text(red)` followed by three paragraphs is one `styled` child, counts as one block, and `#window("src", limit: 1)` shows all three paragraphs with no ellipsis.

## Design (decided)

Add ONE helper to `src/pure.typ`, directly before `#let _blocks(body)`:

```typst
// The top-level children of `body`, with every `styled` scope spread over the
// children it wraps, each re-wrapped in the same styles so a split keeps them.
#let _spread(body) = { … }
```

Semantics: if `body` is `styled`, spread its `child` and wrap each result as `(body.func())(k, body.styles)`. If it is a sequence, return the concatenation of spreading each child that is itself `styled` (whose `child` is a sequence) and keeping every other child as is. Anything else returns `(body,)`. Nested `styled` re-wraps from the inside out, so every piece carries all its scopes. Styles are opaque in Typst, so re-wrapping is the only way to keep them, and it is exact for `#set`. For a `#show` rule it applies the recipe to each piece separately, which differs only for a regex show rule matching across a piece boundary. Note that in a comment.

Then:

1. **ideate** (`src/ideate.typ`): build groups from `_spread(body)` instead of `body.children`. Replace the `if not body.has("children") { return mint(body) }` test with: `let kids = _spread(body); if kids.len() == 1 { return mint(body) }`. A spread child may now be a `styled` node wrapping a heading. So the separator test, and the code that finds a group's leading heading (`lead.func() == heading`), must look through `styled`: add `_unstyled(c)` (loop `while repr(c.func()) == "styled" { c = c.child }`) and test `_unstyled(child).func() == heading and _level-of(_unstyled(child)) == want`. Keep the WRAPPED node in the group, so its styles still render, and read the heading's body, label and level from the unwrapped one.
2. **blank preamble**: `_blank` treats an empty sequence (`repr(c.func()) == "sequence" and c.children.len() == 0`) and a `styled` whose `child` is blank as blank. Then a group that is ONLY rules carries no readable text and holds only blanks/inert nodes plus `styled` wrappers. It must not be minted and must not be dropped (its rules have to apply). The existing `_no-content` path already EMITS a group unwrapped. Make sure a rule-only preamble lands there.
3. **_blocks** (`src/pure.typ`): replace the styled unwrap with iteration over `_spread(body)`, so each spread piece counts as its own block and keeps its styles.

## Locate by anchor

Relative to `core/0.1.1/` in the flight. Search from the flight root if an anchor misses. If it still misses, report and stop.

- `rg -n 'for child in body.children \{' core` → one hit, `src/ideate.typ`, inside `#let ideate(`.
- `rg -n 'if not body.has\("children"\) \{ return mint\(body\) \}' core` → one hit, `src/ideate.typ`.
- `rg -n '#let _blank\(c\)' core` → `src/ideate.typ`. `#let _no-content(group)` is below it.
- `rg -n 'lead.func\(\) == heading' core/0.1.1/src` → the leading-heading detection in the emit loop of `ideate`.
- `rg -n 'while repr\(body.func\(\)\) == "styled"' core` → one hit, in `#let _blocks(body)`, `src/pure.typ`.

## Steps

1. Add `_spread` (and `_unstyled`, in pure.typ beside it, since ideate imports through `idea.typ`/`base.typ`, check it is reachable) with a 3–4 line comment.
2. Ideate changes (design 1, 2).
3. `_blocks` change (design 3).
4. Fixture `test/styled.typ`, compiled `--format html` by a new line in `core/0.1.1/Justfile`'s `test` recipe before the ligaments line, with one file per case or `#context assert` checks on `query(figure.where(kind: "rheo-idea")).len()` (check the actual kind string, `IK` in pure.typ). Cases: the mid-document `#set` body above (expect TWO ideas); the same with `#show strong: emph`; a `#let x = [DEF]` preamble; a `#set text(red)` preamble; a body that begins with `#set text(red)` and three paragraphs, transcluded with `#window(…, limit: 1)` (expect one paragraph shown). Cases needing a separate document get their own small file.
5. Unit asserts for `_spread` in `test/units.typ`: `_spread([a #set text(red) b]).len()` is greater than 1, and `_spread([plain])` is `([plain],)`.

## Non-goals

- Do not change how ids are derived or what counts as a separator other than looking through `styled`.
- Do not touch the plain-text walkers (`_plain-with`, `_body-text-with`) or footnote and citation code.
- Do not touch `core/0.1.0/` or `demo/pure/ligaments.typ` (already failing on `dev`).

## VERIFY

From `core/0.1.1/` in the flight:

1. `typst compile --features html --root . --format pdf test/units.typ /dev/null` exits 0.
2. `typst compile --features html --root . --format html test/styled.typ /dev/null` exits 0 (and every other new styled fixture file the same).
3. `typst compile --features html --root . --format pdf --input rookery-exclude=c --input rookery-include=a test/inputs.typ /dev/null` exits 0.
4. `rg -n '#let _spread\(' src/pure.typ` prints one line.

Touches: core/0.1.1/src/pure.typ, core/0.1.1/src/ideate.typ, core/0.1.1/test/units.typ, core/0.1.1/test/styled.typ, core/0.1.1/Justfile