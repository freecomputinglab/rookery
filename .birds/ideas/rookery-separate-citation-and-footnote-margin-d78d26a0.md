---
id: rookery-separate-citation-and-footnote-margin-d78d26a0
short-id: d7
title: Separate citation and footnote margin modes
priority: 3
labels:
- feat-horizontal-footnotes
deps:
- blocked-by:rookery-cover-the-strip-above-a-pinned-gutter-b7b7f009
closed: true
---
Touches: core/0.1.1/src/template.typ, core/0.1.1/src/state.typ, core/0.1.1/.marrow.typ, core/0.1.1/src/core.css, core/0.1.1/demo/sidenotes/content/mixed.typ, core/0.1.1/demo/sidenotes/check.sh, core/0.1.1/demo/sidenotes/geom.sh

## Goal

Let a project put footnotes and citations in the margin INDEPENDENTLY. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

- `rookery()` gains `citations: auto | "vertical" | "horizontal"`, where `auto` (the default) follows `footnotes:`.
- So `footnotes: "horizontal", citations: "vertical"` keeps margin footnotes but a normal References block with no citation margin notes.
- `footnotes: "vertical", citations: "horizontal"` gives margin citations with footnotes at the bottom.

**THE HARD CONSTRAINT, and why:** Typst's html output must NOT depend on either mode. A mode-dependent `context`/state read in the body path costs extra convergence passes, and on a large project (waterline's main site sits at exactly Typst's 5-pass cap) that breaks the build: "document did not converge within five attempts". So core already emits, always and in both modes:

- each footnote's margin note beside its marker (`<span data-rookery="sidenote" id="sn-B-N">`);
- the bottom Footnotes block;
- a citation margin note after each citation (`<span data-rookery="sidenote" data-rookery-cite="cite">`);
- the References div.

CSS decides visibility from one page-level marker, `<div data-rookery="mode" data-rookery-footnotes="…" hidden>`. This bird only adds a second attribute to that marker and splits the CSS on it.

## What exists (researched; anchors run from core/0.1.1)

- **template.typ.**
  - `rookery(` takes `footnotes: "vertical"`. It is validated in `_validate-config` (`rg -n 'footnotes == "vertical" or footnotes == "horizontal"' src`) and published with `_footnote-mode.update(footnotes)`.
  - `rookery()` emits the marker from the PARAMETER, with no state read, inside a bare `context if _target() == "html" { … }`: `rg -n 'data-rookery: "mode"' src/template.typ`.
  - The option is documented in the banner above `#let rookery(`, in the `footnotes:` paragraph.
- **.marrow.typ.** Minted pages emit the same marker from `_footnote-mode.final()` (`rg -n 'data-rookery: "mode"' .marrow.typ`). That is the one allowed read, since it changes only an attribute.
- **state.typ.** `_footnote-mode = state(` (~308).
- **core.css.**
  - The mode-gated rules start with `:root:has([data-rookery="mode"][data-rookery-footnotes="horizontal"])`, sometimes inside `:where()`: `rg -n 'data-rookery-footnotes="horizontal"' src/core.css`. They cover:
    - showing margin notes on an own card or page body;
    - hiding the own card's Footnotes AND References blocks;
    - the split rule (`:has([data-rookery="sidenote"])`);
    - dead-link styling for `[data-rookery="fn-ref"] a` and `a[role="doc-biblioref"]`;
    - `[data-rookery="sidenote"] [data-rookery-cite] { display: none }` (a citation inside a footnote's margin note stays inline).
  - Citation notes carry `data-rookery-cite`; footnote notes do not.
  - "Own card" means a top-level `[data-rookery="box"]` or `[data-rookery="page-body"]`, not inside a `[data-rookery="window"]`, and not `[data-rookery-gutter="off"]`. `[data-rookery-gutter="on"]` splits regardless.
- **Demo.** `core/0.1.1/demo/sidenotes`: `content/lib.typ`'s `demo()` holds the shared `rookery.with(...)` (`footnotes: "horizontal"`). `just check` runs check.sh plus geom.sh (headless Chromium, `measure()` helper, base64 JSON). `demo/rheo` is vertical.

## Steps

1. **Option.**
   - Add `citations: auto` to `rookery(`, after `footnotes`. Validate it as auto or one of the two strings, in the house style (`` `citations` must be auto, "vertical" or "horizontal" — got … ``).
   - Resolve `auto` to the `footnotes` value.
   - Add `_citation-mode = state("rheo-idea-citation-mode", "vertical")` next to `_footnote-mode`, and publish the resolved value.
   - Document both options together in the banner.
2. **Marker.** Add `data-rookery-citations: <resolved citations>` to the marker in `rookery()` (from the parameter) and in `.marrow.typ` (from `_citation-mode.final()`).
3. **CSS split by kind.** Let HF be `…[data-rookery-footnotes="horizontal"]` and HC be `…[data-rookery-citations="horizontal"]`. On an own card:
   - **Footnote margin notes** (`[data-rookery="sidenote"]:not([data-rookery-cite])`) show under HF. The Footnotes block hides under HF. `[data-rookery="fn-ref"] a` goes dead under HF.
   - **Citation margin notes** (`[data-rookery-cite]`) show under HC. The References block hides under HC. `a[role="doc-biblioref"]` goes dead under HC.
   - **Split** when (HF and the card has a footnote note) or (HC and the card has a citation note), still not `gutter="off"`, and always when `gutter="on"`.

   Windows stay vertical in every mode, and the nested-cite rule stays. Keep the comment that says why the mode lives in CSS, and extend it by one sentence for the second attribute.
4. **Demo.** Add a second horizontal-footnotes page, `content/mixed.typ`, with `citations: "vertical"`. It applies the same `rookery.with(...)` but overrides `citations`, and holds one idea with a footnote and a citation.

   If `demo()` cannot take an override, add a `citations: auto` parameter to `demo()` and forward it. `rookery()` is project-wide state, last value wins, but the marker is PER PAGE from the parameter. Check which one this page's CSS reads: the marker. Then check that the minted pages (which read `.final()`) are unaffected in the assertions, or assert only on `mixed.html`.
5. **Assertions.**
   - `check.sh`: `mixed.html`'s marker carries `data-rookery-citations="vertical"`, and `index.html`'s carries `"horizontal"`.
   - `geom.sh`, on `mixed.html`:
     - the footnote note computes `display: block`;
     - the citation note computes `none`;
     - the References div shows, and the Footnotes block does not;
     - an `a[role="doc-biblioref"]` computes `pointer-events: auto`.

   The existing index.html assertions must still pass.

## Non-goals

- No change to Typst's element structure in any mode.
- No new state read in any body path.
- No JavaScript.
- `display-bibliography` is a separate bird that depends on this one.

## VERIFY

1. `cd core/0.1.1/demo/sidenotes && just check` passes, with both the check.sh and geom.sh OK lines.
2. `cd core/0.1.1/demo/rheo && just check` passes.
3. `cd core/0.1.1/demo/rheo && just check-typst` passes. Point `TYPST_PACKAGE_PATH` at a scratch dir holding `rookery/core/0.1.1 -> <flight>/core/0.1.1`, and do not touch ~/.cache.
4. Setting `citations: "sideways"` makes `rheo compile .` in demo/sidenotes fail with a message containing `` `citations` must be ``. Revert afterwards.