---
id: rookery-render-notes-mode-citations-through-one-8b635f07
short-id: 8b6
title: Fix notes-mode citation promotion
priority: 3
labels:
- refactor-notes-citations
deps:
- blocked-by:rookery-walk-footnotes-in-captions-attributions-f55e5dc8
closed: true
closed-at: 2026-11-22T10:31:20+01:00
---
## Goal

Under `citations: "notes"`, `_promote-cites` (`core/0.1.1/src/bib.typ`) walks each idea body and turns every normal-form citation into one of rookery's own footnote markers, which `_footnoted` then numbers. Fix its three defects WITHOUT changing that design: the walk stays, and so do its literal footnote markers.

## Defects (measured, typst 0.15.1, html export, from `core/0.1.1/`)

1. **Crash on a citation with a supplement.** The test `node.form == "normal"` reads a field that exists only when the author set it: `cite(<k>, supplement: [ch. 2]).fields()` is `(key: <k>, supplement: [ch. 2])`, with no `form`. So this fails with `field "form" in cite is not known at this point`:
   ```typst
   #import "/src/lib.typ": *
   #show: rookery.with(citations: "notes")
   #idea("x")[A #cite(<k>, supplement: [ch. 2]) b.]
   #bibliography(bytes("@book{k, title={T}, author={A}, year={2020}}"), style: "chicago-notes")
   ```
   `cite`'s default form is `"normal"`, so the fix is `node.at("form", default: "normal") == "normal"`.
2. **Positional-argument crash.** Its `.has("body")` branch rebuilds every node with a hand-rolled chain ending in `(node.func())(r, ..fields)`, which passes everything by name. So under notes mode, an idea containing `#rotate(5deg)[a]`, `#align(right)[..]`, `#place(top)[..]`, `#columns(2)[..]` or `$underbrace(x, "n")$` fails with `unexpected argument: …`. The shared helper `_rebody(node, body)` in pure.typ already rebuilds all of these correctly.
3. **Citations in content-valued fields are missed.** The walk descends only through `children`, `body` and `child`, so a citation in a figure `caption:`, a `quote(attribution: ..)` or a term item's `term`/`description` is not promoted. `_margin-cite`'s notes-mode safety net then renders it as an inline full reference instead of a footnote.

## Precondition

This bird is blocked by the bird "Walk footnotes in captions, attributions and terms" (`rookery-walk-footnotes-in-captions-attributions-f55e5dc8`). That bird:
- adds `_refield(node, changes)` to pure.typ, which rebuilds a node with some content fields replaced (`terms.item` positionally, `figure`/`quote` by name);
- makes `_footnotes`/`_number-footnotes` claim footnote markers inside `caption`, `attribution`, `term` and `description`. Without that, a citation promoted inside a caption here would become a marker nobody numbers, and would escape to the page-end endnotes.

If `rg -n '^#let _refield\(' core/0.1.1/src` prints nothing in the flight, stop and report: the precondition has not landed.

## Design (decided)

Change ONLY `_promote-cites` in bib.typ, mirroring the walker shape in pure.typ's `_number-footnotes` after that bird:

1. `cite` test: `node.at("form", default: "normal") == "normal"`.
2. `.has("children")`: if the mapped `kids == node.children`, return `node`; else `_relabel(_rechild(node, kids), node)` (as now).
3. `.has("body")`: replace the whole `if node.func() == link … else { fields … }` chain with `if r == node.body { return node }` then `_relabel(_rebody(node, r), node)`.
4. Before the generic cases (after the IK/WK stop): `figure` (kind not IK/WK) → promote `body` and `caption` (when not none); `quote` → `body` and `attribution` (when content); `terms.item` → `term` and `description`. Return `node` when nothing changed, else rebuild with `_refield(node, changes)` (and `_rebody` for the body where `_refield` does not take it, as `_refield` documents).
5. Leave everything else: the `std.footnote` and `metadata` stops, the `ref` case, `mint`, `_full-cite`, `_margin-cite`.

## Locate by anchor

Relative to the flight root; widen to the flight root if an anchor misses; if still gone, report and stop.

- `rg -n '^#let _promote-cites\(node, keys\)' core/0.1.1/src` → one hit, `src/bib.typ` (~279).
- `rg -n 'node.form == "normal"' core/0.1.1/src` → one hit, inside it (the doomed text).
- `rg -n '^#let _refield\(|^#let _rebody\(|^#let _rechild\(' core/0.1.1/src` → `src/pure.typ`.
- `rg -n 'test/field-notes.typ' core/0.1.1/Justfile` → the line to add the new fixture after.

## Steps

1. Apply design 1–4 to `_promote-cites`. Update its banner comment so it names the three fields and says it rebuilds only what changed; follow the repo `CLAUDE.md` comment style (describe the present, no history).
2. Add fixture `core/0.1.1/test/cites.typ` (if a file of that name exists, use `test/notes-cites.typ`), with `#show: rookery.with(citations: "notes")`, an inline `#bibliography(bytes("@book{k, title={T}, author={A}, year={2020}}"), style: "chicago-notes")` at the end, and one `#idea` holding: `#cite(<k>, supplement: [ch. 2])`; `#rotate(5deg)[a]`; `#figure([i], caption: [cap @k])`; `#quote(block: true, attribution: [Who @k])[q]`; `/ Term: desc @k`. Add `typst compile --features html --root . --format html test/cites.typ /dev/null` to the Justfile `test` recipe right after the `test/field-notes.typ` line.

## Non-goals

- No `show cite` rule replacing the walk, no native Typst footnotes, counters or `query`: numbering is decided during the walk on purpose (see the banner above `_footnoted` in bib.typ).
- Do not touch `_footnotes`, `_number-footnotes`, `_refield`, `_margin-cite`, `_full-cite`, `core/0.1.0/`, or `demo/pure/ligaments.typ` (already failing).

## VERIFY

From `core/0.1.1/` in the flight:

1. `typst compile --features html --root . --format html test/cites.typ /tmp/cites.html` exits 0.
2. `rg -c 'doc-endnotes' /tmp/cites.html` prints nothing (exit 1).
3. `rg -o 'data-rookery="footnote"' /tmp/cites.html | wc -l` prints 4 (the supplement, caption, attribution and term citations).
4. `typst compile --features html --root . --format pdf test/units.typ /dev/null` exits 0, and `test/field-notes.typ`, `test/positional.typ`, `test/styled.typ` still compile with `--format html`.

Touches: core/0.1.1/src/bib.typ, core/0.1.1/test/cites.typ, core/0.1.1/Justfile