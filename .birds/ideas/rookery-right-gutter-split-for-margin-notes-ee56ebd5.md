---
id: rookery-right-gutter-split-for-margin-notes-ee56ebd5
short-id: e
title: Right gutter split for margin notes
priority: 3
labels:
- feat-horizontal-footnotes
deps:
- blocked-by:rookery-margin-citations-in-horizontal-mode-1d1bc418
closed: true
---
Touches: core/0.1.1/src/pure.typ, core/0.1.1/src/state.typ, core/0.1.1/src/idea.typ, core/0.1.1/src/window.typ, core/0.1.1/src/ideate.typ, core/0.1.1/src/template.typ, core/0.1.1/src/theme.typ, core/0.1.1/src/bib.typ, core/0.1.1/src/core.css, core/0.1.1/demo/sidenotes/content/index.typ, core/0.1.1/demo/sidenotes/check.sh, core/0.1.1/demo/sidenotes/geom.sh, core/0.1.1/demo/sidenotes/Justfile

## Goal

In `@rookery/core` (package `core/0.1.1`, pure Typst + CSS, NO JavaScript), each idea card gets its own RIGHT GUTTER to hold its margin notes. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

- **The split.** A top-level card that carries margin notes (footnotes or citations, in `footnotes: "horizontal"` mode) is split into a text column on the left and a gutter on the right. The gutter defaults to 1/3 of the card's width. The notes float into that gutter, so they never extend past the card's right edge.
- **Cards without notes** keep the full width, as today.
- **Per-idea override.** A new display flag, `display-right-gutter`, controls the split. It takes `auto`, `true` or `false`, like every other `display-*` flag:
  - `auto` (default): split only when the card holds a note;
  - `true`: always split;
  - `false`: never split, and that idea's footnotes and citations fall back to the vertical blocks under the card.
- **Project default.** `rookery(display-right-gutter: …)` sets the default for the project.
- **Gutter size.** A new theme option `right-gutter` sets the gutter's fraction of the card, e.g. `rookery(right-gutter: 40%)`. It is exposed to CSS as `--idea-right-gutter`, a UNITLESS number (`0.4`), so a site can also override it in CSS.

This replaces the viewport-clamp width rule that the margin-note CSS currently uses.

## What exists now (researched)

- **Margin notes.** In horizontal mode, `_footnoted(body)` (core/0.1.1/src/bib.typ, `rg -n '#let _footnoted' core/0.1.1/src`) mints each footnote marker as `<sup data-rookery="fn-ref">` immediately followed by `<span class="idea-sidenote" data-rookery="sidenote">`. Citations likewise get a `<span data-rookery="sidenote" data-rookery-cite="cite">` right after the inline cite.
  - Horizontal is decided in `_footnoted` as `_footnote-mode.final() == "horizontal" and _target() == "html"`.
  - `_refs-block` (bib.typ) adds `hidden: "hidden"` to the references div under the same condition.
  - `_in-sidenote` / `_margin-cite` implement the citation half. The citation work may have landed with slightly different helper names: find them with `rg -n 'horizontal' core/0.1.1/src/bib.typ`.
- **Current note CSS.** In core/0.1.1/src/core.css, the `[data-rookery="sidenote"] {` rule (`rg -n '\[data-rookery="sidenote"\] \{' core/0.1.1/src`, one hit) is `float: right; clear: right; display: block;` plus a width that uses the viewport:
  - `--_w: max(0px, min(var(--idea-sidenote-width, 14rem), calc(50vw - 50% - var(--idea-sidenote-gap, 2rem) - 1rem)));`
  - `width: var(--_w); margin-right: calc(-1 * (var(--_w) + var(--idea-sidenote-gap, 2rem)));`
  - plus typography, colour and a left rule.

  The property table at the top of core.css documents `--idea-sidenote-width` and `--idea-sidenote-gap`.
- **Card DOM.** `<body>` → `<figure>` → `<div class="idea-box" data-rookery="box">` → `<p>` holding the marker and note. A transcluded window renders as `<figure>` → `<div data-rookery="window">` → `<details>` → `<div data-rookery="window-body">` → `<p>`.
  - Nothing in core.css makes the box or its figure a block formatting context: no flow-root, overflow, flex/grid, contain or container-type on either. **Keep it that way.** A float outside the card must be able to push the card's notes down; a sibling bird adds gutter blocks that rely on this.
  - The box's left rule and indent come from the `[data-rookery="box"],` / `[data-rookery="window"] {` rule (~823, `border-left` + `padding-left` using `--idea-rule-width` and `--idea-pad`). Read that rule for the exact fallbacks.
  - `display-frame: false` adds the attribute `data-rookery-bare`, which drops the rule and the indent.
- **display-* plumbing** (model it on `display-frame` exactly):
  - `_DISPLAY-KEYS = (` in core/0.1.1/src/pure.typ (~975) lists the 9 keys.
  - `#let _resolve-display(dict, flags, where)` (pure.typ ~996) merges them: an explicit flag beats the `display:` dict, which beats `auto`.
  - `#idea(` (core/0.1.1/src/idea.typ:68) declares the `display-*` params and passes them to `_resolve-display` at `let display = _resolve-display(` (~105).
  - The unknown-argument message strings ending `and display-title.",` in idea.typ (~124) and window.typ (~192) enumerate every flag by hand. Add the new one to both.
  - `#window` (window.typ:79) declares all flags for parity but honours only some. Declare the new flag there and do NOT honour it, like `display-context`.
  - `#ideate` (ideate.typ:322) forwards to `idea.with(...)` (~433). Check how it forwards a flag like `display-date`, and make `display-right-gutter` reach `#idea` the same way.
  - The project default is a `rookery(` param `display-frame: auto` (template.typ), validated in `_validate-config` and stored in per-key states that `_display-final(display, keys)` (state.typ ~264) reads to resolve a remaining `auto` at render time.
  - The resolved flag reaches the box's attrs in idea.typ ~575-586. Anchor: `rg -n 'data-rookery-bare": "bare"' core/0.1.1/src`.
- **Theme lengths to CSS variables:**
  - `#let _THEME-KEYS = (` in core/0.1.1/src/theme.typ (~79) maps each key to a CSS variable, e.g. `"pad": "--idea-pad",`.
  - `_resolve-theme` in template.typ validates the values (lengths via the `("rule-width", "pad", "label-size")` tuple, ~311).
  - `_themed(attrs)` (theme.typ ~106) writes them as inline `style="--idea-…"` on the elements it wraps, including the box.

## Design (prototyped in headless Chromium before filing; the numbers held)

Let `f` be `var(--idea-right-gutter, 0.3333)`, a unitless number.

1. **Splitting a card.** `padding-right: calc(f * 100%)`. Padding percentages resolve against the containing block, the `<figure>`, whose width is the card's width. So the gutter is exactly `f` × the card.
2. **A note inside a card's paragraph.** Its `100%` is the paragraph width, which equals `card × (1 − f) − inset`, where the inset is the card's padding-left plus its border-left. So the gutter width in the note's own terms is:

   `--_g: calc((100% + var(--_inset)) * f / (1 - f))`

   with `width: calc(var(--_g) - var(--idea-sidenote-gap, 1.5rem))` and `margin-right: calc(-1 * var(--_g))`.

   The prototype (card 900px, f = 1/3) put every note's right edge on the card's right edge to the pixel. Two notes on one line stacked (clear: right). A float placed before the card was cleared by the card's first note.
3. **`--_inset`** is a private custom property:
   - on a split top-level `[data-rookery="box"]` and `[data-rookery="window"]`: `calc(var(--idea-pad, <fallback>) + var(--idea-rule-width, <fallback>))`, using the same fallbacks as the ~823 rule;
   - on `[data-rookery-bare]`: `0px`;
   - on a window nested inside a card, add that window's own pad and rule to the inherited value. Name a second private property for this, e.g. `--_inset-outer`, since a property cannot refer to its own inherited value.

   A note inside a list item or blockquote is narrower by that element's indent. That is a known, accepted imprecision; say so in one comment line.
4. **Which cards split** (CSS; `:has()` does the `auto` detection):
   - top-level boxes/windows (not nested in another box or window) matching `:has([data-rookery="sidenote"])` and not `[data-rookery-gutter="off"]`;
   - any top-level box with `[data-rookery-gutter="on"]`.

   Top-level means not a descendant of another `[data-rookery="box"]`/`[data-rookery="window"]`; use `:not([data-rookery="box"] *, [data-rookery="window"] *)`. A nested window never splits; its notes float into its host's gutter.

## Steps

1. **Display key.** In `core/0.1.1/src/pure.typ`, add `"right-gutter"` to `_DISPLAY-KEYS`. Add `display-right-gutter: auto` to `#idea`, `#window` (declared, not honoured) and `#ideate`'s forwarding, and to both enumerating message strings.
2. **Project default.** Add a `rookery(` param `display-right-gutter: auto`, validated and stored exactly like `display-frame`. Document it in the banner above `#let rookery(` next to the `footnotes:` paragraph.
3. **Box attribute.** In `core/0.1.1/src/idea.typ` where the box attrs are built, resolve the flag (it may still be `auto`; resolve through `_display-final` the way `frame` is). Add `data-rookery-gutter: "on"` when it is true and `"off"` when it is false. Add nothing when it is `auto`.
4. **Vertical fallback for `false`.** Give `_footnoted` a named parameter `horizontal: auto`, and give `_refs-block` one too.
   - When it is `false`, the function behaves as vertical regardless of `_footnote-mode`: a footnotes block, a visible references block, no margin citations.
   - `auto` keeps the current mode check.
   - In idea.typ, pass `horizontal: false` at the `_footnoted(body)` and `_refs-block(...)` call sites (`rg -n '_footnoted\(body\)' core/0.1.1/src/idea.typ`, two sites) when the resolved flag is false.
   - Leave the callers in window.typ and transclusion.typ alone.
5. **Theme option.** Add `"right-gutter": "--idea-right-gutter"` to `_THEME-KEYS`, and a `rookery(` param `right-gutter: none`. `_resolve-theme` accepts only a Typst `ratio` strictly between `0%` and `100%` and emits it as the unitless number string `str(r / 100%)`. Otherwise it asserts with `@rookery/core: \`right-gutter\` must be a ratio between 0% and 100%, e.g. 40% — got …`.
6. **CSS.** In `core/0.1.1/src/core.css`:
   - replace the `--_w` viewport-clamp width and margin in `[data-rookery="sidenote"]` with the design above, keeping the typography, colour, rule and hover rules;
   - add the split rules and the `--_inset` definitions;
   - update the property table: remove the `--idea-sidenote-width` row, keep `--idea-sidenote-gap` (default `1.5rem`), and add `--idea-right-gutter` (unitless, default `0.3333`, "fraction of a split card given to its right gutter").

   Comment the two non-obvious facts: padding `%` resolves against the figure, and a float's `%` resolves against its paragraph, hence the `(1 − f)` algebra. Also comment that the box must never become a block formatting context. One header comment for the section; no banner dividers (see the repo CLAUDE.md "Comment style").
7. **Demo.** In `core/0.1.1/demo/sidenotes/content/index.typ`:
   - add `right-gutter: 40%` to the `rookery.with(...)`;
   - add an idea `plain-wide` with two paragraphs and NO footnotes or citations;
   - add an idea `forced-gutter` with `display-right-gutter: true` and no notes;
   - add an idea `no-gutter` with `display-right-gutter: false` and one footnote.
8. **Geometry check.** Add `core/0.1.1/demo/sidenotes/geom.sh` (executable) and a `geom` recipe in that demo's Justfile. Make `check` depend on it: `check: clean build` then `./check.sh && ./geom.sh`. The script:
   - copies `build/html/index.html` to `build/html/_geom.html` (same directory, so relative stylesheet links still resolve);
   - injects, before `</body>`, a `<script>` that measures with `getBoundingClientRect()` and writes the results as JSON into `document.body.dataset.out`;
   - runs `timeout 60 chromium --headless=new --disable-gpu --no-sandbox --window-size=1400,900 --dump-dom build/html/_geom.html`;
   - greps out `data-out="…"`, unescapes `&quot;`, and asserts in python3.

   It asserts, for f = 0.4 with 1px tolerance:
   - (a) In `margin-note`'s card, every non-window sidenote's right edge equals the card box's right edge, and its left edge is at least the paragraph's right edge.
   - (b) The card's computed `padding-right` equals `0.4 ×` its width (read it via `getComputedStyle`).
   - (c) `plain-wide`'s paragraph right edge is within 1px of its box's right edge (no split). So is `no-gutter`'s, and `no-gutter`'s card contains a `data-rookery="footnotes"` block.
   - (d) `forced-gutter`'s computed `padding-right` equals `0.4 ×` its width.
   - (e) The two same-line notes stack: the second's top is at least the first's bottom.

   Locate each card by its idea id. Check the built HTML for which attribute carries the id. The existing `check.sh` assertion that `data-rookery="footnotes"` appears nowhere must now exclude the `no-gutter` card.

## Non-goals

- No JavaScript in core.
- Do NOT add gutter blocks or any API for putting arbitrary content in the gutter. A separate bird does that on top of this one.
- Do NOT make the box or figure a flex/grid/flow-root/container.
- No mobile or narrow-screen fallback.
- Do not change vertical-mode output, `demo/rheo`, or paged/epub output.

## VERIFY

1. `cd core/0.1.1/demo/sidenotes && just check` ends with `demo/sidenotes OK`, followed by the geometry script's own OK line.
2. `cd core/0.1.1/demo/rheo && just check` ends with `demo/rheo OK`.
3. Setting `right-gutter: 150%` in the demo makes `rheo compile .` fail with a message containing `` `right-gutter` must be ``. Revert afterwards.
4. `rg -n 'idea-right-gutter' core/0.1.1/src/core.css core/0.1.1/src/theme.typ` hits both files, and `rg -n 'idea-sidenote-width' core/0.1.1/src` finds nothing.
5. `rg -n 'display-right-gutter' core/0.1.1/src/idea.typ core/0.1.1/src/window.typ core/0.1.1/src/template.typ` hits all three files.