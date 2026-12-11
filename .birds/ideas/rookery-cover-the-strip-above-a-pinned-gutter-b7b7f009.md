---
id: rookery-cover-the-strip-above-a-pinned-gutter-b7b7f009
short-id: b7
title: Cover the strip above a pinned gutter block, theme minted notes
priority: 4
labels:
- feat-horizontal-footnotes
deps:
- blocked-by:rookery-keep-the-title-hat-and-footer-in-the-a2cde03e
closed: true
---
Touches: core/0.1.1/src/core.css, core/0.1.1/.marrow.typ, core/0.1.1/demo/sidenotes/content/lib.typ, core/0.1.1/demo/sidenotes/check.sh, core/0.1.1/demo/sidenotes/geom.sh

## Goal

Two fixes to `@rookery/core`'s horizontal footnote mode. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

1. **Cover the strip above a pinned gutter block.**
   - A `#gutter(body, sticky: true)` block pins at `top: var(--idea-gutter-top, 0px)`. On a site with a sticky header, `--idea-gutter-top` is the header's height plus a gap (waterline sets `7rem`).
   - While the block is pinned, margin notes and citation notes scroll up through the gap between the viewport top and the block's top edge, and show there.
   - The block must paint an opaque cover from the viewport top down to its own top edge, as wide as the block, so notes disappear behind it. That is the style of https://anil.recoil.org/ideas/tessera-ghost-roads, whose contents box has a fade beneath it.
2. **Theme colours on minted pages.**
   - A theme's colours (`rookery(theme: ..)`: `--idea-border-color`, `--idea-link-color`, …) arrive as INLINE custom properties on the elements that `_themed(attrs)` (core/0.1.1/src/theme.typ) wraps: the card box, a minted page's head, and its footer.
   - The minted page's `<div data-rookery="page-body">` (core/0.1.1/.marrow.typ) is NOT wrapped with `_themed`. So margin notes inside it (their left rule is `border-left: 2px solid var(--idea-border-color, …)`, their number uses `var(--idea-link-color, …)`) fall back to core's defaults instead of the theme. Seen on waterline's blog, whose theme colours every other border.

## What exists (researched; anchors run from core/0.1.1)

- **core.css**
  - `[data-rookery="gutter"][data-rookery-sticky] {` (~1943) is `position: sticky; top: var(--idea-gutter-top, 0px); z-index: …; background: var(--idea-gutter-background, Canvas);`.
  - The property-table rows for `--idea-gutter-top` and `--idea-gutter-background` are at ~91-93.
  - The margin-note rules are `[data-rookery="sidenote"]` and `[data-rookery="sidenote-number"]`.
- **.marrow.typ.** The page body is emitted with `attrs: (class: _c("page-body"), data-rookery: "page-body")` plus a `data-rookery-gutter` attribute, which the bird "Keep the title, hat and footer in the text column" (this bird depends on it) adds. The head and footer already pass their attrs through `_themed(...)`; see the `"footer"` element's `attrs: _themed((class: _c("footer"), data-rookery: "footer"))`. `_themed` is already imported in `.marrow.typ`'s `#import "@rookery/core:0.1.1": …` line.
- **Demo.** `core/0.1.1/demo/sidenotes`: the shared `rookery.with(...)` lives in `content/lib.typ`'s `demo()`, and `content/blocks.typ` has a page-level `#gutter(sticky: true)` followed by enough text to scroll. `geom.sh` measures in headless Chromium through a `measure()` helper (base64 JSON), and `just check` runs check.sh and geom.sh.

## Steps

1. **Cover.** Add `[data-rookery="gutter"][data-rookery-sticky]::before`:
   - `content: ""; position: absolute; left: 0; right: 0; bottom: 100%; height: var(--idea-gutter-top, 0px); background: var(--idea-gutter-background, Canvas); pointer-events: none;`;
   - the sticky block is positioned, so it is the pseudo-element's containing block.

   Also add a short fade below the block, as `::after` with `top: 100%` and a height of `1.5rem`: `background: linear-gradient(to bottom, var(--idea-gutter-background, Canvas), transparent)`, with `pointer-events: none`.

   The block's own `z-index` must stay above the margin notes (check what it is). Comment in one line that the cover spans exactly the gap `--idea-gutter-top` leaves, so it only works when a site sets that to its header's height plus gap.
2. **Theme on the page body.** In `.marrow.typ`, pass the page body's attrs through `_themed(...)`, the same way the footer does, keeping the existing attributes.
3. **Demo.**
   - In `content/lib.typ`'s `demo()`, add a theme with a distinctive border and link colour: `theme: (border-color: rgb("#cc3300"), link-color: rgb("#0055aa"))`. Check the exact theme key names in theme.typ's `_THEME-KEYS` and use those.
   - Set `--idea-gutter-top` for the demo page, so the cover has a non-zero height. The demo has no stylesheet of its own, so pass it through the theme if core offers a key for it. Otherwise add `content/demo.css` via the demo's rheo.toml `[html.assets]` or `css_stylesheet` (see how `core/0.1.1/demo/rheo/rheo.toml` handles any stylesheet), and add that file to your report.
4. **Assertions.**
   - `geom.sh`, on `blocks.html` after `scrollTo(0, 1500)`: the sticky block's `::before` computes `height` equal to `--idea-gutter-top`, and its top (block top minus that height) is within 1px of 0. Read pseudo-element styles with `getComputedStyle(el, '::before')`.
   - `geom.sh`, on minted `ideas/margin-note.html`: a visible sidenote's computed `border-left-color` equals the theme's border colour (`rgb(204, 51, 0)`), and the page body's own computed `--idea-border-color` is non-empty.
   - `check.sh`: minted `ideas/margin-note.html`'s `data-rookery="page-body"` element carries a `style` attribute that contains `--idea-border-color`.

## Non-goals

- No JavaScript.
- Do not change the gutter block's width, float or sticky offset.
- Do not theme anything else.
- Do not touch waterline; its alignment and background colour are a separate bird.

## VERIFY

1. `cd core/0.1.1/demo/sidenotes && just check` passes, with both the check.sh and geom.sh OK lines.
2. `cd core/0.1.1/demo/rheo && just check` passes.
3. `rg -n 'data-rookery-sticky\]::before' core/0.1.1/src/core.css` finds the rule.