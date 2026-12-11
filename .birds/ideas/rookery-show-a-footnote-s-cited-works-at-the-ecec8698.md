---
id: rookery-show-a-footnote-s-cited-works-at-the-ecec8698
short-id: ec
title: Show a footnote's cited works at the end of its margin note
priority: 3
labels:
- feat-horizontal-footnotes
deps:
- blocked-by:rookery-never-split-a-page-body-fetched-into-a-536c00d9
closed: true
---
Touches: core/0.1.1/src/bib.typ, core/0.1.1/src/state.typ, core/0.1.1/src/core.css, core/0.1.1/demo/sidenotes/check.sh, core/0.1.1/demo/sidenotes/geom.sh

## Goal

In `@rookery/core`'s horizontal mode, a citation written INSIDE a footnote currently shows its reference nowhere. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

Seen on waterline's `ideas/birdkeeping.html`. Footnote 1 ends "… (Wajcman 2009, p.131)."
- The citation's own margin-note span (`<span data-rookery="sidenote" data-rookery-cite="cite">Wajcman, Gérard. 2009. …</span>`) is emitted INSIDE the footnote's margin note, mid-sentence.
- core.css hides it with `[data-rookery="sidenote"] [data-rookery-cite] { display: none; }`, to avoid a note inside a note.
- The References block is hidden too, because citations are in the margin.

Wanted: when citations are in the margin, every work cited inside a footnote has its full reference shown DIRECTLY BELOW that footnote's text, inside the same margin note, one per line, after the footnote's closing punctuation.

CSS cannot move the existing mid-sentence span to the end of the note. So Typst appends a small refs block at the end of each footnote's margin note. It has to be emitted the same way in EVERY mode, with CSS deciding visibility. Typst's output must never depend on the footnote or citation mode, because each mode-dependent difference costs convergence passes, and the waterline main site already sits at Typst's cap of 5.

## What exists (researched; anchors run from core/0.1.1)

- `#let _fn-side(b, n, body)` in src/state.typ (~527) builds `<span class="idea-sidenote" id="sn-B-N" data-rookery="sidenote">`, holding the number span, a space and `body`.
- In src/bib.typ, `_footnoted` calls it as `_number-footnotes(body, 1, n => _fn-ref(b, n) + _fn-side(b, n, notes.at(n - 1))).node` (~264). `notes` are the raw footnote bodies.
- `#let _cite-scan(node)` (bib.typ ~42) walks content in order. It returns `(kind: "cite", key: …)` for every `ref` and `cite` node, and `(kind: "claim", …)` for nested windows and ideas.
  - It counts a `ref` to an idea (`@idea:x`, a link to another note, NOT a bibliography entry) as a "cite" too.
  - Core recognises note labels by the prefix `_pfx()` (state.typ: `#let _pfx() = _prefix.final() + ":"`, default `"idea:"`).
  - `cite(label(k), form: "full")` on a non-bibliography label is a compile error, so the scan's keys must be filtered.
- The page-wide `show cite: _margin-cite` rule (bib.typ) passes `form: "full"` cites through untouched, so a full cite emitted here does not spawn a margin note of its own.
- **core.css.** Mode-gated rules test `[data-rookery="mode"][data-rookery-citations="horizontal"]` and `…[data-rookery-footnotes="horizontal"]`, inside `@media (min-width: 769px)` blocks. Below 769px everything is vertical. Windows are always vertical. The nested-cite hide rule is at ~1932.
- **Demo.** `core/0.1.1/demo/sidenotes/content/index.typ`'s `margin-note` has a footnote citing `@lamport1994` ("A fourth paragraph with a footnote whose body itself cites a work#footnote[Citing @lamport1994 here, …]"). `index.html` has citations horizontal; `mixed.html` has citations vertical. `just check` runs check.sh and geom.sh (headless Chromium, `measure()`, base64 JSON).

## Steps

1. **Keys.** In bib.typ, add `_footnote-cite-keys(body)`. It returns the de-duplicated, in-order keys of `(kind: "cite")` entries from `_cite-scan(body)`, EXCLUDING any key that starts with `_pfx()`.
   - `_pfx()` reads `_prefix.final()`, a state set once per project whose default is almost always the real value, so it does not flip between passes.
   - It must be read inside the `context` that `_footnoted` already opens.
2. **Emit.** Give `_fn-side` a named `refs: ()` parameter. When it is non-empty, append after the body: `html.elem("span", attrs: (class: _c("sidenote-refs"), data-rookery: "sidenote-refs"), refs.map(k => html.elem("span", attrs: (data-rookery: "sidenote-ref"), cite(label(k), form: "full"))).join())`.
   - Pass `refs: _footnote-cite-keys(notes.at(n - 1))` from `_footnoted`.
   - Emit it always, in every mode. Do not gate on the mode.
3. **CSS.**
   - `[data-rookery="sidenote-refs"]` is `display: none` by default.
   - Inside `@media (min-width: 769px)`, under citations-horizontal, on an own card or page body (not inside a window), `[data-rookery="sidenote"] [data-rookery="sidenote-refs"]` is `display: block; margin-top: .35em;`, and each `[data-rookery="sidenote-ref"]` is `display: block`.
   - Keep the existing nested-cite hide rule.
   - The citation links inside are already dead-styled on own cards, and that stays true.
   - Put one comment on why the block exists: a footnote's inline citation note sits mid-sentence, so the full references are gathered at the note's end.
4. **Assertions.**
   - `check.sh`: `index.html`'s `margin-note` footnote margin note (the `sn-*` span whose text starts "Citing") contains a `data-rookery="sidenote-refs"` holding "Lamport". A footnote with no citation has no refs span.
   - `geom.sh` at 1440px:
     - on `index.html`, that refs span computes `display: block`, and its top is at least the footnote text's first line top, i.e. it is inside the note, below the text;
     - on `mixed.html` (citations vertical), any refs span computes `none`;
     - at 700px on `index.html`, `none`.

## Non-goals

- Do not remove the inline nested citation span; it stays, hidden.
- No change to the bottom Footnotes block. In vertical mode, the References block covers these citations.
- No state reads beyond `_pfx()`.
- No JavaScript.

## VERIFY

1. `cd core/0.1.1/demo/sidenotes && just check` passes.
2. `cd core/0.1.1/demo/rheo && just check` passes.
3. `cd core/0.1.1/demo/rheo && just check-typst` passes. Point `TYPST_PACKAGE_PATH` at a scratch dir holding `rookery/core/0.1.1 -> <flight>/core/0.1.1`, and do not touch ~/.cache.
4. `rg -n 'sidenote-refs' core/0.1.1/src/state.typ core/0.1.1/src/core.css` hits both files.

Orchestrator follow-up after landing, not VERIFY: compile the waterline main site against the landing with `--iterations`. It must stay at 5 passes or fewer, and `ideas/birdkeeping.html`'s footnote 1 must show the Wajcman reference.