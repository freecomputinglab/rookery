---
id: rookery-use-native-footnotes-own-only-their-750a125e
short-id: '75'
title: Use native footnotes, own only their placement
priority: 3
labels:
- refactor-native-footnotes
- parked
deps: []
closed: false
---
**Paths (updated 2026-12-26).** Packages now live under `packages/`. Paths below name `packages/core/0.2.2`, the unreleased core that bird 94 ("Calendar sources keep undated todos via stamp") cuts. Core 0.2.0 and 0.2.1 are published and never edited. If 0.2.2 has been released by the time this flies, cut the next patch with `just bump core 0.2.2 <next>` and use that directory.

## Parked (2026-11-22)

Flown once and cast. Two blockers, both measured:

- Under rheo, `show footnote.entry: none` written in a page (or in a package that page applies) never reaches the endnote section. Typst styles `<section role="doc-endnotes">` with the styles shared by the WHOLE document body, and rheo puts its `rheo-handle` anchor figures (rendered as `<div id=..>` by `rheo.typ`) before the page's `#include`, outside any rule the page installs. Only rheo itself could install the rule at document level (e.g. an opt-in `[html]` flag), which no rheo-tests reference output depends on.
- Reading footnote numbers from a `counter` through `context` and collecting bodies by `query` cost extra layout passes: `packages/core/0.2.2/demo/rheo` (already at 5 passes) stopped converging, and the banner above `_footnoted` in `bib.typ` records the same counter approach failing on a large real site. A show rule on rookery's own `<rkfn>` marker fires and avoids the endnotes, but has the same counter/query convergence problem.

The literal-number walk stays. Its concrete defects are fixed by the birds that replaced this one.

## Goal

Authors write Typst's own `#footnote`. Rookery stops rebuilding content trees to find and renumber footnotes, and only decides WHERE notes appear: a per-idea block (`footnotes: "vertical"`) or side notes (`"horizontal"`). If Typst later places HTML footnotes properly by itself, the rookery layer is a handful of show rules and one `query`, and can be deleted without any author's file changing.

## Why (measured on typst 0.15.1, html export)

- `show footnote: none` and `show footnote: it => …` do NOT remove a footnote's entry from the page-end `<section role="doc-endnotes">`. That much of rookery's banner above `FNK` (pure.typ) is correct.
- But **`show footnote.entry: none` DOES remove it**. With it installed, a footnote body appears nowhere unless rookery puts it somewhere. An empty `<section role="doc-endnotes">` with one empty `<li>` per note remains, and needs hiding with CSS.
- A per-idea `query(selector(footnote).after(start).before(end))` between two `metadata` markers returned, in document order, footnotes in plain prose, in a figure `caption:`, inside a `#context` block, and in math. Rookery's current walker (`_footnotes`) misses the caption and `context` ones, which then collide with Typst's own endnote numbering.
- Prototype (worked):
  ```typst
  #show footnote.entry: none
  #let idea(name, body) = {
    [#metadata(name) <idea-start>]
    body
    context {
      let s = query(selector(<idea-start>).before(here())).last().location()
      let fns = query(selector(footnote).after(s).before(here()))
      html.elem("ol", fns.map(f => html.elem("li", f.body)).join())
    }
  }
  ```

What this replaces today: `_footnotes` and `_number-footnotes` (pure.typ) walk and REBUILD the whole body to swap each footnote for rookery's marker (`FNK`, a `metadata` with a `rookery-fn` payload), and rookery exports its own `footnote` (idea.typ) that shadows `std.footnote`. That causes: compile errors (`#footnote(<l>)` repeating a note → `cannot add content and label`; `@fnx` to a labelled footnote → `label <fnx> does not exist`; any std footnote option under `#import "@rookery/core:…": *`), ignored `#set footnote(numbering: …)` and `counter(footnote)` updates, and footnotes in captions, `context` and show-rule output escaping into the page's own endnotes.

## Design (decided)

1. **Template** (`src/template.typ`): replace the rule `show FNK: it => std.footnote(it.value.rookery-fn)` with `show footnote.entry: none`. Add a CSS rule to `src/core.css` hiding `section[role="doc-endnotes"]`. Native footnotes outside any idea then render nowhere, which is a regression for prose outside ideas, so ALSO emit a page-level note block at the end of the page for footnotes NOT inside any idea (query all footnotes, drop those that fall inside an idea's start/end marker pair, render the rest with `_fn-block-html`). If that turns out to need more than ~20 lines, stop and report instead of building it.
2. **`_footnoted`** (bib.typ, the one function every idea and window renders its body through): replace the walk with markers and a query, keeping its CURRENT output markup exactly (`_fn-ref`, `_fn-side`, `_fn-block-html` in state.typ, all unchanged, so `core.css` keeps working):
   - step `_fn-block` as now and read `b`;
   - emit a start marker, then the body under two scoped rules: `counter(footnote).update(0)` before it, so numbering restarts per idea as it does today, and `show footnote: it => context { let n = counter(footnote).at(it.location()).first(); _fn-ref(b, n) + (if html { _fn-side(b, n, it.body, refs: _footnote-cite-keys(it.body)) }) }`. Respect `it.numbering` when it is a string or function: pass `numbering(it.numbering, n)` text to the marker instead of `str(n)`. That needs `_fn-ref`/`_fn-side` to accept a display string, so add an optional `shown:` named argument defaulting to `str(n)`;
   - then an end `context` that queries footnotes between the start marker and `here()` and renders `_fn-block-html(notes.map(f => f.body), b)`.
   - Paged and EPUB targets keep their current behaviour (vertical block only, no side notes), as the current `if _target() != "html"` branch does.
3. **Delete**: `FNK` and its banner, `_footnotes`, `_number-footnotes` (pure.typ), the exported `footnote` (idea.typ ~755) and its entry in `src/lib.typ` if listed, and every `rookery-fn` payload reader. In `links.typ`, the `rookery-fn` branch of `_outbound` goes too: a native footnote's body is a normal content field, so the generic `.fields()` recursion below it already reaches it.
4. **Nested ideas/windows**: today `_footnotes` STOPS at a nested IK/WK figure so a parent does not list its children's notes. Keep that: when querying, drop footnotes whose location falls between a nested idea's own start/end markers. Using a distinct marker label per `_fn-block` value `b` makes this a matter of filtering by the nearest enclosing start marker.
5. **Citations**: `_promote-cites` and `_full-cite` still produce FNK markers today. Bird "Render notes-mode citations through one show rule" (depends on this one) replaces them. In THIS bird, make `_promote-cites`'s `mint` produce `std.footnote(_full-cite(target, supplement))` instead of the FNK metadata, which is the minimum to keep `citations: "notes"` compiling. Don't redesign it.

## Locate by anchor

Relative to `packages/core/0.2.2/` in the flight. Search from the flight root if an anchor misses. If it still misses, report and stop.

- `rg -n '#let _footnoted-inner\(' core` → `src/bib.typ`. Also `#let _footnoted\(body\)` directly below it.
- `rg -n 'show FNK: it => std.footnote' core` → `src/template.typ`.
- `rg -n '^#let FNK = <rkfn>' core` → `src/pure.typ`. `#let _footnotes\(node\)` and `#let _number-footnotes\(` follow it.
- `rg -n '^#let footnote\(body\)' core` → `src/idea.typ`.
- `rg -n 'rookery-fn' packages/core/0.2.2/src` → every payload reader to remove (pure.typ, bib.typ, links.typ, state.typ, template.typ, idea.typ).
- `rg -n '#let _fn-side\(|#let _fn-ref\(|#let _fn-block-html\(' packages/core/0.2.2/src` → `src/state.typ`.
- Unit tests that name the deleted functions: `rg -n '_footnotes|_number-footnotes|rkfn|FNK' packages/core/0.2.2/test`. Rewrite those that test the BEHAVIOUR (numbering, nesting) against the new path, and delete those that only test the deleted helpers.

## Steps

1. Template rule swap and CSS (design 1).
2. Rewrite `_footnoted` / `_footnoted-inner` (design 2, 4).
3. Make `_promote-cites` mint native footnotes (design 5).
4. Delete the old machinery (design 3). Then `rg -n 'rkfn|FNK|rookery-fn|_number-footnotes|_footnotes\(' packages/core/0.2.2/src` must print nothing.
5. Add a fixture `test/footnotes.typ` (compiled `--format html` by a new line in the `test` recipe of `packages/core/0.2.2/Justfile`, before the ligaments line) with: two ideas each holding two footnotes (numbering restarts per idea); a footnote in a figure caption and one inside `#context [..]`; `#set footnote(numbering: "a")`; `A#footnote[x] <fn1> and B#footnote(<fn1>)`; `C#footnote[y] <fny> see @fny`; a footnote in prose outside any idea; a nested `#idea` inside an idea's body. Use `assert`s inside `context` over `query(footnote)` counts and the rendered note blocks where practical; at minimum the file must compile.

## Non-goals

- Do not change the HTML/CSS class names or element shapes of `_fn-ref`, `_fn-side`, `_fn-block-html`, beyond the optional `shown:` argument.
- Do not touch `_strip-labelled`, `_rebody`, ideate, plain-text walkers.
- Do not redesign citations beyond design point 5.
- Do not touch `packages/core/0.1.0/`. Do not fix `demo/pure/ligaments.typ` (already failing).

## VERIFY

From `packages/core/0.2.2/` in the flight:

1. `typst compile --features html --root . --format pdf test/units.typ /dev/null` exits 0.
2. `typst compile --features html --root . --format html test/footnotes.typ /tmp/fn.html` exits 0, and `rg -c 'data-rookery="footnote"' /tmp/fn.html` is at least 4.
3. `typst compile --features html --root . --format html test/positional.typ /dev/null` exits 0 (from the earlier rebuild bird).
4. `rg -n 'rkfn|FNK|rookery-fn|_number-footnotes' src` prints nothing.

## Human follow-up after landing (not for the worker)

A consuming site may import the removed `footnote` by name (`#import "@rookery/core:0.2.0": footnote, …`). Drop `footnote` from such import lists BEFORE moving rookery's `dev` bookmark, or the site stops compiling. Then compare a footnote-heavy page (a dissertation chapter) before and after.

Touches: packages/core/0.2.2/src/bib.typ, packages/core/0.2.2/src/pure.typ, packages/core/0.2.2/src/idea.typ, packages/core/0.2.2/src/lib.typ, packages/core/0.2.2/src/links.typ, packages/core/0.2.2/src/state.typ, packages/core/0.2.2/src/template.typ, packages/core/0.2.2/src/core.css, packages/core/0.2.2/test/units.typ, packages/core/0.2.2/test/footnotes.typ, packages/core/0.2.2/Justfile