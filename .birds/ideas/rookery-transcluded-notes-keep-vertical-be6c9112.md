---
id: rookery-transcluded-notes-keep-vertical-be6c9112
short-id: be
title: Transcluded notes keep vertical footnotes
priority: 3
labels:
- feat-horizontal-footnotes
deps:
- blocked-by:rookery-gutter-blocks-for-the-right-gutter-2484c360
closed: true
---
Touches: core/0.1.1/src/state.typ, core/0.1.1/src/bib.typ, core/0.1.1/src/transclusion.typ, core/0.1.1/src/window.typ, core/0.1.1/src/gutter.typ, core/0.1.1/src/core.css, core/0.1.1/src/template.typ, core/0.1.1/demo/sidenotes/content/index.typ, core/0.1.1/demo/sidenotes/check.sh, core/0.1.1/demo/sidenotes/geom.sh

## Goal

In `@rookery/core`'s horizontal footnote mode (`rookery(footnotes: "horizontal")`), a note TRANSCLUDED somewhere else always renders its footnotes and citations VERTICALLY: a Footnotes block and a visible References block at the bottom of the transcluded body, as in vertical mode. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

- "Transcluded" means a `#window`, and also `#idea-body`, the chromeless body render in core/0.1.1/src/window.typ.
- Margin notes appear only on a note's own card: its page, its minted page, and wherever it is written with `#idea`.
- A `#gutter` block inside a transcluded body renders as an ordinary block in the flow, not floated.

The motivating case: the ohrg.org blog homepage windows every post, and each of those windows must show its footnotes and references at the bottom.

(Search previews are a separate bird in the search package, because they are fetched and rebuilt client-side.)

## What exists (researched; the prerequisites have landed)

- `_footnoted(body, horizontal: auto)` in core/0.1.1/src/bib.typ (`rg -n '#let _footnoted' core/0.1.1/src`) renders a body's footnotes.
  - Inside its `context` it decides horizontal as `_footnote-mode.final() == "horizontal" and _target() == "html"`, unless its `horizontal:` parameter is `false`.
  - When horizontal, it mints `_fn-ref + _fn-side` inline, applies `show cite: _margin-cite`, and skips `_fn-block-html`.
- `_refs-block(keys, …, horizontal: auto)` (bib.typ) adds `hidden: "hidden"` to the references div under the same condition.
- `_margin-cite(it)` (bib.typ) already consults a state, `_in-sidenote`, via `context`. That is the model for the new state below.
- The parameter names above come from the "Right gutter split for margin notes" bird. If they differ, find the real ones with `rg -n 'horizontal' core/0.1.1/src/bib.typ`.
- Transcluded render sites that call `_footnoted`/`_refs-block`, as of filing:
  - `_window-content(` in core/0.1.1/src/transclusion.typ (`rg -n '#let _window-content' core/0.1.1/src`, ~101), with calls at ~287, ~296-297 and ~321;
  - the nested-note rebuild in transclusion.typ ~443/~452, which runs INSIDE a window's transcluded body;
  - `#idea-body` in window.typ, `let inner = _footnoted(shown) + _refs-block(` (~495).
- `#gutter(body, sticky: false)` lives in core/0.1.1/src/gutter.typ, from the "Gutter blocks for the right gutter" bird. On html it emits `<div data-rookery="gutter">`.
- core/0.1.1/src/core.css never splits a `[data-rookery="window"]`; only boxes split. There may be leftover window selectors in the gutter/sidenote rules. Check with `rg -n 'data-rookery="window"\] \[data-rookery="(gutter|sidenote)"' core/0.1.1/src/core.css`, and remove any that turn out dead after this change.
- The demo `core/0.1.1/demo/sidenotes/`:
  - its `index.typ` has a `host-note` whose body is `#window(<margin-note>)`;
  - `check.sh` currently asserts that the window replay CARRIES its own sidenotes, with a distinct block number;
  - `geom.sh` measures layout in headless Chromium.

## Steps

1. **State.** In `core/0.1.1/src/state.typ`, next to `_in-sidenote`, add `#let _in-window = state("rheo-idea-in-window", 0)`. It is a depth, because windows nest.
2. **Mark transcluded ranges.** In transclusion.typ's `_window-content` and in window.typ's `#idea-body`, wrap the rendered output of each target branch as `_in-window.update(n => n + 1) + <output> + _in-window.update(n => n - 1)`. Cover the html branch at least; the paged branch is harmless either way.

   Put both updates INSIDE whatever `_bracket(...)`/figure the output already sits in, so they do not change the element structure other code walks. Note the Typst pitfall: a line that STARTS with `+` after a newline parses as a unary plus. Keep each `a + b` on one line, or wrap it in parens.
3. **Honour it.**
   - In `_footnoted`, `_refs-block` and `_margin-cite`, treat `_in-window.get() > 0` as "not horizontal". They already run inside `context`; `_refs-block` may need one.
   - In `gutter.typ`, when `_in-window.get() > 0`, return `block(body)` instead of the floated div.
4. **Docs.** One sentence in the `footnotes:` paragraph of the banner above `#let rookery(` in template.typ: transcluded notes (`#window`, `#idea-body`) always render footnotes and citations vertically.
5. **Demo and checks.**
   - In `demo/sidenotes/content/index.typ`, give `host-note` a second transclusion: `#window(<margin-note>)` is already there; add a window of an idea that has a citation, if `margin-note`'s own citation does not already cover that.
   - In `check.sh`, replace the "window replay carries its own sidenotes" assertion. Inside the `data-rookery="window"` element of `index.html`: there is NO `data-rookery="sidenote"`, there IS a `data-rookery="footnotes"` block with the same number of items as `margin-note` has footnotes, and its `data-rookery="references"` div is NOT `hidden`.
   - Keep the assertions that the card itself carries sidenotes and a hidden References block.
   - In `geom.sh`, assert that the window's paragraphs span the window's full content width: no gutter, 1px tolerance.

## Non-goals

- Do not touch the search package; the preview is a separate bird.
- Do not change the card or minted-page rendering, or vertical mode.
- No JavaScript.

## VERIFY

1. `cd core/0.1.1/demo/sidenotes && just check` passes, with both the check.sh and geom.sh OK lines.
2. `cd core/0.1.1/demo/rheo && just check` ends with `demo/rheo OK`.
3. `rg -n '_in-window' core/0.1.1/src/bib.typ core/0.1.1/src/gutter.typ core/0.1.1/src/transclusion.typ core/0.1.1/src/window.typ` hits all four files.