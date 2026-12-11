---
id: rookery-rebuild-only-changed-nodes-in-strip-f5bc2e2c
short-id: f5
title: Rebuild only changed nodes in _strip-labelled
priority: 4
labels:
- fix-positional-rebuild
deps: []
closed: true
closed-at: 2026-11-22T09:49:55+01:00
---
## Problem

Every `#idea` body passes through `_strip-labelled` (transclusion.typ), which is called by `_flatten` at registration time. `_strip-labelled` rebuilds EVERY node it visits, even a node it has not changed. Its generic branch is

```typst
let fields = node.fields()
let _ = fields.remove("body")
let _ = fields.remove("label", default: none)
(node.func())(r, ..fields)
```

which passes every remaining field BY NAME. Elements whose constructor takes a second argument POSITIONALLY then fail, and so does the whole compile. Measured on typst 0.15.1:

| inside any `#idea` body | error |
|---|---|
| `#align(right)[a]` | `unexpected argument: alignment` |
| `#place(top)[a]` | `unexpected argument: alignment` |
| `#rotate(5deg)[a]` | `unexpected argument: angle` |
| `#columns(2)[a]` | `unexpected argument: count` |
| `$underbrace(x, "n")$` (also `overbrace`, `underbracket`, `overbracket`, `underparen`, `overparen`, `undershell`, `overshell`) | `unexpected argument: annotation` |

Minimal repro, a file at the package root (`core/0.1.1/`):

```typst
#import "/src/lib.typ": *
#show: rookery
#idea("x")[#rotate(5deg)[a]]
```

The same copy-pasted rebuild also lives in `_number-footnotes` (pure.typ) and `_promote-cites` (bib.typ). **Do not touch those two.** Bird "Use native footnotes, own only their placement" and bird "Render notes-mode citations through one show rule" delete them outright, and both depend on this bird.

## Design (decided, do not revisit)

1. **Leave unchanged nodes untouched.** `_strip-labelled` only ever changes something when it meets a labelled-helper figure (`kind == _LK-labelled`), which it replaces with `[]`. After recursing, compare the result with the original slot. If it is equal (`==` on content works in Typst), return `node` itself, not a rebuilt copy. Almost every node then comes back as itself, and no constructor is ever called for it, whatever the element is.
2. **For a node that really did change, rebuild through one helper**, `_rebody(node, body)` in `src/pure.typ`, placed directly after `_rechild` (anchor below). It holds the positional special cases in ONE place: the four `_strip-labelled` already has (`link(dest, body)`, `enum.item(number?, body)`, `html.elem(tag, attrs:, body)`, `math.class(class, body)`), plus `align(alignment, body)`, `place(alignment, body)` (keep `float`, `clearance`, `dx`, `dy`, `scope` as named, when present), `rotate(angle, body)`, `columns(count, body)` (keep `gutter` named), and the brace family `math.underbrace` / `math.overbrace` / `math.underbracket` / `math.overbracket` / `math.underparen` / `math.overparen` / `math.undershell` / `math.overshell` (body FIRST, then `annotation` positional when present). Everything else keeps today's generic `(node.func())(body, ..fields)`. For each positional special case, remove that field from `fields` and pass the rest by name. Don't drop named fields.
3. `_strip-labelled`'s `has("children")` branch gets the same unchanged check: if every kid equals the original child, return `node`.

`transclusion.typ` imports `pure.typ` indirectly (through `base.typ`). Check that `_rechild` is visible there. It is used there today, so `_rebody` placed beside it will be too.

## Locate by anchor

Paths are relative to the package `core/0.1.1/` in the flight. Search from the flight root if an anchor misses. If it still misses, report and stop.

- `rg -n '#let _strip-labelled\(node\)' core` → one hit, `core/0.1.1/src/transclusion.typ` (~line 424). The function to change.
- `rg -n '#let _rechild\(node, kids\)' core/0.1.1` → one hit, `src/pure.typ` (~line 677). Put `_rebody` directly after this function.
- `rg -n -- '---- _body-text / _body-plain' core/0.1.1/test` → one hit in `test/units.typ`. Add the new test section directly BEFORE this heading comment.

## Steps

1. Add `_rebody(node, body)` to `src/pure.typ` after `_rechild`, per design point 2, with a two-line comment saying which constructors take a positional argument and why the table exists.
2. Rewrite `_strip-labelled`'s `has("body")` branch to: recurse, return `node` if the result `==` `node.body`, else `_relabel(_rebody(node, r), node)`. Do the same for the `has("children")` branch (unchanged kids → `node`).
3. Add a unit section `// ---- _rebody / _strip-labelled — positional constructors ----` to `test/units.typ`, importing `_rebody` and `_strip-labelled` the way the file already imports other private names (look at the `#import "/src/lib.typ": (` block at the top, and check that `_strip-labelled` is reachable from `lib.typ`. If it is not, import it from `"/src/transclusion.typ"`). Assert:
   - for each of `align(right)[a]`, `place(top)[a]`, `rotate(5deg)[a]`, `columns(2)[a]`, `$underbrace(x, "n")$`, `link("https://a.b")[a]`: `_strip-labelled(c) == c`;
   - `_rebody(rotate(5deg)[a], [b]) == rotate(5deg)[b]`, and the same shape for `align`, `columns` and `math.underbrace(x, "n")` (body `[y]`).
4. Add a demo or fixture compile that puts each element from the table above inside an `#idea` (the repro file shape, one `#idea` per element), at `test/positional.typ`, and add it to the `test` recipe in `core/0.1.1/Justfile` as a third `typst compile --features html --root . --format html test/positional.typ /dev/null` line, BEFORE the existing `demo/pure/ligaments.typ` line.

## Non-goals

- Do not edit `_number-footnotes`, `_footnotes` (pure.typ), `_promote-cites` (bib.typ), or anything else about footnotes and citations.
- Do not change what `_strip-labelled` strips.
- Do not touch `core/0.1.0/` (tagged release).
- Do not fix `demo/pure/ligaments.typ`. Its assertion `unfiltered ideas-view must bind the aggregate ideas key exactly once` already fails on `dev`, so leave it.

## VERIFY

From `core/0.1.1/` in the flight:

1. `typst compile --features html --root . --format pdf test/units.typ /dev/null` exits 0.
2. `typst compile --features html --root . --format html test/positional.typ /dev/null` exits 0.
3. `typst compile --features html --root . --format pdf --input rookery-exclude=c --input rookery-include=a test/inputs.typ /dev/null` exits 0.
4. `rg -c 'fn _rebody|#let _rebody' src/pure.typ` prints `1`.

Do not use `just test` as the pass signal (the ligaments demo already fails).

Touches: core/0.1.1/src/pure.typ, core/0.1.1/src/transclusion.typ, core/0.1.1/test/units.typ, core/0.1.1/test/positional.typ, core/0.1.1/Justfile