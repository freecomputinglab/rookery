---
id: rookery-gutter-blocks-for-the-right-gutter-2484c360
short-id: '2'
title: Gutter blocks for the right gutter
priority: 3
labels:
- feat-horizontal-footnotes
deps:
- blocked-by:rookery-right-gutter-split-for-margin-notes-ee56ebd5
closed: true
---
Touches: core/0.1.1/src/gutter.typ, core/0.1.1/src/lib.typ, core/0.1.1/src/core.css, core/0.1.1/src/template.typ, core/0.1.1/demo/sidenotes/content/blocks.typ, core/0.1.1/demo/sidenotes/geom.sh, core/0.1.1/demo/sidenotes/check.sh

## Goal

Give `@rookery/core` (package `core/0.1.1`, pure Typst + CSS, NO JavaScript) a public function that places a block of arbitrary content in the RIGHT GUTTER. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

```
#gutter(body, sticky: false)
```

- A gutter block goes to the TOP of the gutter at the point where it is written. Margin notes and citations generated after it are pushed down below it, rather than overlapping it.
- It works in two places:
  - **at page level, before the ideas.** It then sits at the top of the gutter of the split cards that follow it. This is how a site puts a contents panel beside its posts. A consuming site (waterline) will wrap `@rheo/contents-panel`'s panel in `#gutter(sticky: true)[…]`; core itself knows nothing about contents panels.
  - **inside an idea's body.** It then sits in that card's own gutter.
- `sticky: true` pins the block to the top of the viewport while its containing block scrolls past, with an opaque background, so notes scroll underneath it (the style of https://anil.recoil.org/ideas/tessera-ghost-roads).

## What exists when this flies (from the prerequisite bird "Right gutter split for margin notes")

Check that each resolves before starting, and report a miss rather than recreating anything:

- In core/0.1.1/src/core.css:
  - split cards get `padding-right: calc(var(--idea-right-gutter, 0.3333) * 100%)`;
  - `[data-rookery="sidenote"]` floats right with `clear: right`, `--_g: calc((100% + var(--_inset)) * f / (1 - f))`, `width: calc(var(--_g) - var(--idea-sidenote-gap, 1.5rem))` and `margin-right: calc(-1 * var(--_g))`;
  - `--_inset` is the card's pad + rule (0 on bare cards).

  Find them with `rg -n -- '--_g|--_inset|idea-right-gutter' core/0.1.1/src/core.css`.
- The box and its `<figure>` are deliberately NOT block formatting contexts. That is what lets a float placed before a card push the card's notes down. The prototype confirmed this in headless Chromium: a right float of width `f × column` placed before the card was cleared by the card's first note, and `position: sticky` on that float held it at `top: 0` while the page scrolled.
- `core/0.1.1/demo/sidenotes/` has `just check`, which runs `check.sh` and `geom.sh`. `geom.sh` copies a built page to `build/html/_geom.html`, injects a measuring `<script>` that writes JSON into `document.body.dataset.out`, runs `chromium --headless=new --disable-gpu --no-sandbox --window-size=1400,900 --dump-dom`, and asserts on the JSON in python3. Extend it rather than writing a second harness.
- Module layout: `core/0.1.1/src/lib.typ` re-exports modules with `#import "x.typ": *` lines (`rg -n '#import "bib.typ": \*' core/0.1.1/src`). A new module is added the same way.

## Steps

1. **Module.** Create `core/0.1.1/src/gutter.typ`. Give it one header comment saying what a gutter block is and the one constraint it relies on: no block formatting context between the block and the notes it displaces. Define:

   ```
   #let gutter(body, sticky: false) = context {
     if _target() == "html" {
       html.elem("div", attrs: (class: _c("gutter"), data-rookery: "gutter")
         + (if sticky { ("data-rookery-sticky": "sticky") } else { (:) }), body)
     } else { block(body) }
   }
   ```

   Import whatever `_target`/`_c` come from (state.typ/base.typ), following how the other modules import them. Assert that `sticky` is a bool, with a message in the house style (`@rookery/core: \`gutter\`'s \`sticky\` must be true or false — got …`). Re-export it from lib.typ.
2. **CSS.** In `core/0.1.1/src/core.css`, next to the margin-note rules:
   - `[data-rookery="gutter"]`: `float: right; clear: right; display: block; margin-bottom: .6em; box-sizing: border-box;`.
     - At page level its `100%` is the column, the same basis as the card's padding. Use `width: calc(var(--idea-right-gutter, 0.3333) * 100% - var(--idea-sidenote-gap, 1.5rem))` with no negative margin.
     - Inside a card (`[data-rookery="box"] [data-rookery="gutter"]`; windows never split, and a later bird renders a gutter block inside a window as a plain block), use the SAME `--_g` width and margin algebra as `[data-rookery="sidenote"]`. Factor it into a shared selector list rather than copying it.
   - `[data-rookery="gutter"][data-rookery-sticky]`: `position: sticky; top: var(--idea-gutter-top, 0px); z-index: 5; background: var(--idea-gutter-background, Canvas);`.
   - Add `--idea-gutter-top` and `--idea-gutter-background` to the property table at the top of core.css.
   - Comment that a page-level gutter block sits beside full-width text if the cards after it do not split. So a page with one should set `display-right-gutter: true` project-wide.
3. **Docs.** In the banner above `#let rookery(` in template.typ, add two or three sentences to the `footnotes:` / right-gutter paragraph pointing at `#gutter` and at the `display-right-gutter: true` advice.
4. **Demo.** Add `core/0.1.1/demo/sidenotes/content/blocks.typ`, a second vertebra in that demo project. It must import and apply the same `rookery.with(...)` configuration as `index.typ`. If that means duplicating the config, move it into a `content/lib.typ` with a `#let demo(doc)` wrapper, the way `core/0.1.1/demo/rheo/content/lib.typ` does, and add `exclude = ["lib.typ"]` under `[spine]` in the demo's rheo.toml. Its content:
   - at page level, before any idea: `#gutter(sticky: true)[#strong[Contents] #lorem(30)]`;
   - an idea `after-panel` whose FIRST paragraph carries a footnote;
   - an idea `own-block` whose body starts with `#gutter[Card aside]`, followed by a paragraph with a footnote;
   - enough following text (e.g. `#lorem(600)`) that the page scrolls.
5. **Geometry.** Extend `geom.sh` to also measure `build/html/blocks.html` (a second `_geom-blocks.html` copy). Assert, 1px tolerance:
   - (a) The page-level gutter block's right edge equals the `after-panel` card's right edge.
   - (b) `after-panel`'s first sidenote's top is at least the page-level block's bottom (displaced below it).
   - (c) In `own-block`, the card's gutter block's right edge equals that card's right edge, and the footnote's sidenote's top is at least that gutter block's bottom.
   - (d) After `window.scrollTo(0, 1500)`, the sticky block's `getBoundingClientRect().top` is within 1px of 0. Measure in the same injected script, after the other measurements.
6. **Static assertion.** Extend `check.sh`: `blocks.html` contains exactly one `data-rookery-sticky="sticky"` element, and it carries `data-rookery="gutter"`.

## Non-goals

- No JavaScript in core.
- No knowledge of `@rheo/contents-panel` in core: no class names, no imports.
- No automatic "contents" block.
- No mobile or narrow-screen fallback.
- Do not change how margin notes are sized; they come from the prerequisite bird.

## VERIFY

1. `cd core/0.1.1/demo/sidenotes && just check` passes, with both the check.sh and geom.sh OK lines printed.
2. `cd core/0.1.1/demo/rheo && just check` ends with `demo/rheo OK`.
3. `rg -n '#let gutter\(body, sticky: false\)' core/0.1.1/src/gutter.typ` finds one hit, and `rg -n '"gutter.typ"' core/0.1.1/src/lib.typ` finds one.
4. Passing `sticky: "yes"` to the demo's page-level `#gutter` makes `rheo compile .` fail with a message containing `` `sticky` must be true or false ``. Revert afterwards.