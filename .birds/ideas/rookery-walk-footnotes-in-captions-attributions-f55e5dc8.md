---
id: rookery-walk-footnotes-in-captions-attributions-f55e5dc8
short-id: f55
title: Walk footnotes in captions, attributions and terms
created-at: 2026-11-22T10:29:23+01:00
priority: 3
labels:
- fix-field-footnotes
deps: []
closed: true
closed-at: 2026-11-22T10:30:10+01:00
---
## Problem

Every `#idea` body with a footnote passes through two walkers in `core/0.1.1/src/pure.typ`: `_footnotes(node)` collects footnote bodies, and `_number-footnotes(node, next, mint)` rebuilds the body, replacing each footnote marker with its number. They must stay in step: the n-th body `_footnotes` collects is the n-th marker `_number-footnotes` numbers. Both have two defects, measured on typst 0.15.1, html export, from `core/0.1.1/`:

1. **Positional-argument crash.** `_number-footnotes`'s `.has("body")` branch rebuilds every node through a hand-rolled list of special cases, ending in `(node.func())(r.node, ..fields)`, which passes every field BY NAME. So an idea that has a footnote AND contains `#rotate(5deg)[a]` (also `#align(right)[..]`, `#place(top)[..]`, `#columns(2)[..]`, `$underbrace(x, "n")$`) fails the whole compile with `unexpected argument: angle` (or `alignment`, `count`, `annotation`). The same crash was already fixed in `_strip-labelled` (transclusion.typ) by adding the helper `_rebody(node, body)` to pure.typ and by returning a node untouched when nothing under it changed. These two walkers were left alone at the time and still crash.
2. **Footnotes in content-valued FIELDS escape.** The walkers only descend through `children`, `body` and `child`. A rookery `#footnote[..]` in a figure's `caption:`, a `quote`'s `attribution:` or a term list item (`/ Term: desc#footnote[..]`, whose content sits in the fields `term` and `description`) is never claimed. It falls through to the template's fallback rule and becomes a native Typst footnote, so it appears in the page-end `<section role="doc-endnotes">` instead of the idea's Footnotes block. Measured: all three appear in that section today.

Repro, a file at `core/0.1.1/`:

```typst
#import "/src/lib.typ": *
#show: rookery
#idea("x")[A#footnote[one] #rotate(5deg)[a]]
#idea("y")[B#footnote[two]

#figure([img], caption: [cap#footnote[CAPNOTE]])

#quote(block: true, attribution: [Who#footnote[ATTRNOTE]])[q]

/ Term: desc#footnote[TERMNOTE]
]
```

## Design (decided)

Change ONLY `_footnotes` and `_number-footnotes` in `src/pure.typ`, plus one new helper beside `_rebody`.

1. **Rebuild only what changed, through the shared helpers.** In `_number-footnotes`:
   - `.has("children")` branch: after computing `kids`, `if kids == node.children { return (node: node, next: cur) }`, else rebuild with `_rechild` + `_relabel` as now.
   - `.has("body")` branch: replace the whole `if node.func() == link … else { fields … }` chain with `if r.node == node.body { return (node: node, next: r.next) }` then `_relabel(_rebody(node, r.node), node)`. `_rebody` already handles `link`, `enum.item`, `html.elem`, `math.class` and the positional elements.
   - `.has("child")` (styled) branch: unchanged.
   This is exactly the shape `_strip-labelled` (transclusion.typ) already has; copy it.
2. **Walk the three content-valued fields, in document order.** Add these cases to BOTH walkers, AFTER the existing IK/WK stop and BEFORE the generic `children`/`body` cases:
   - `figure` (any kind other than IK/WK): `body`, then `caption` when `node.at("caption", default: none) != none`. The caption is a `figure.caption` element whose own content is its `body`, so recursing into it with the same walker works.
   - `quote`: `body`, then `attribution` when present and of type content.
   - `terms.item`: `term`, then `description`.
   `_footnotes` concatenates what each part yields, in that order. `_number-footnotes` threads `next` through the parts in that order, and returns the node untouched when no part changed.
3. **New helper** `_refield(node, changes)` in pure.typ directly after `_rebody`: rebuilds `node` with the fields named in the dictionary `changes` replaced, keeping every other field. `terms.item` takes `term` and `description` POSITIONALLY: `terms.item(term, description)`. `figure` and `quote` take `body` positionally and everything else by name: `(node.func())(body, ..rest)`, where `rest` is `node.fields()` minus `body` and `label`, with `changes` applied. Reattach the label with `_relabel`. Measured: `figure(body, caption: <a figure.caption element>)` is accepted, and so is `terms.item(t.term, [new])`. Comment it in 1–2 lines; a later change reuses it for citations.

## Locate by anchor

Relative to the flight root. If an anchor misses, search from the flight root; if it still misses, report and stop.

- `rg -n '^#let _footnotes\(node\)' core/0.1.1/src` → one hit, `src/pure.typ` (~599).
- `rg -n '^#let _number-footnotes\(node, next, mint\)' core/0.1.1/src` → one hit, `src/pure.typ` (~724). Its doomed generic rebuild: `rg -n '\(node.func\(\)\)\(r.node, ..fields\)' core/0.1.1/src` (one hit, inside it).
- `rg -n '^#let _rebody\(node, body\)' core/0.1.1/src` → `src/pure.typ` (~678). `_rechild` and `_relabel` sit just above it.
- The model to copy: `rg -n '^#let _strip-labelled\(node\)' core/0.1.1/src` → `src/transclusion.typ`.
- `rg -n 'test/styled.typ' core/0.1.1/Justfile` → the `test` recipe line to add the new fixture after.

## Steps

1. Add `_refield` (design 3).
2. Rewrite the `children`/`body` branches of `_number-footnotes` (design 1).
3. Add the field cases to both walkers (design 2). Update the comment above `_footnotes` (it currently says the walk descends only through content children) so it names the three fields. Follow the repo `CLAUDE.md` comment style: describe the code as it stands, no history.
4. Add fixture `core/0.1.1/test/field-notes.typ` holding the repro above, and a line `typst compile --features html --root . --format html test/field-notes.typ /dev/null` in the Justfile `test` recipe directly after the `test/styled.typ` line.
5. Add unit asserts to `core/0.1.1/test/units.typ`: `_footnotes` on a `figure(.., caption: [c#footnote[x]])` returns one body; on `terms.item([t], [d#footnote[y]])` returns one body; `_number-footnotes` on a node with no footnote returns that same node (`==`).

## Non-goals

- Do not touch `_promote-cites` (bib.typ), `_strip-labelled`, `_rebody`'s existing cases, or the plain-text walker `_text-with`.
- Do not switch to native Typst footnotes, counters, `query`, or `show footnote` rules. Numbers are decided during the walk ON PURPOSE (see the banner above `_footnoted` in bib.typ: a layout-time counter did not converge on a large site).
- Do not touch `core/0.1.0/` or `demo/pure/ligaments.typ` (already failing).

## VERIFY

From `core/0.1.1/` in the flight:

1. `typst compile --features html --root . --format html test/field-notes.typ /tmp/field-notes.html` exits 0.
2. `rg -c 'doc-endnotes' /tmp/field-notes.html` prints nothing (exit 1): no footnote escaped.
3. `rg -o 'data-rookery="footnote"' /tmp/field-notes.html | wc -l` prints 5 (one, two, CAPNOTE, ATTRNOTE, TERMNOTE in the Footnotes blocks).
4. `typst compile --features html --root . --format pdf test/units.typ /dev/null` exits 0, and `test/positional.typ` and `test/styled.typ` still compile with `--format html` to `/dev/null`.

Touches: core/0.1.1/src/pure.typ, core/0.1.1/test/field-notes.typ, core/0.1.1/test/units.typ, core/0.1.1/Justfile