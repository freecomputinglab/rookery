---
id: rookery-keep-the-title-hat-and-footer-in-the-a2cde03e
short-id: a2
title: Keep the title, hat and footer in the text column
priority: 4
labels:
- feat-horizontal-footnotes
deps: []
closed: true
---
Touches: core/0.1.1/.marrow.typ, core/0.1.1/src/core.css, core/0.1.1/demo/sidenotes/content/lib.typ, core/0.1.1/demo/sidenotes/content/index.typ, core/0.1.1/demo/sidenotes/check.sh, core/0.1.1/demo/sidenotes/geom.sh

## Goal

On a split page or card, in `@rookery/core`'s horizontal footnote mode, EVERYTHING that belongs to the note keeps to the text column (the left `1 − f` of the width), not just the body. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

Three defects, seen on waterline's blog:

1. **The minted page's title runs full width.** On a minted note page (`ideas/<slug>.html`, built by `core/0.1.1/.marrow.typ`), the note renders as three SIBLINGS: `<div data-rookery="head">` (the hat/tab and the `<h1>`), then `<div data-rookery="page-body">`, then `<footer data-rookery="footer">` (Context/Backlinks). core.css only splits the page body, so the head and the footer still span the full width. The sticky gutter block (e.g. a contents panel) then overlaps the title and the footer.
2. **The hat's date isn't aligned with the text edge.** The date (`[data-rookery="date"]`, pushed right by `[data-rookery="tab"] > [data-rookery="date"] { margin-left: auto; }`) must end exactly at the text column's right edge, on minted pages AND on split `[data-rookery="box"]` cards.
3. **`display-right-gutter` never reaches minted pages.** `.marrow.typ` emits the page body with no `data-rookery-gutter` attribute. So a project with `rookery(display-right-gutter: true)` (waterline's blog) still gets a full-width minted page for a note that has no margin notes, and a per-note `#idea(display-right-gutter: ..)` is ignored there too.

## What exists (researched; anchors run from core/0.1.1)

- **`.marrow.typ`.** The page body is emitted with `attrs: (class: _c("page-body"), data-rookery: "page-body"),` (~383). The head comes from the `_head(` call before it, and the footer from the `"footer"` `html.elem` after it. `rec.display` is the note's own resolved display dict (keys include `"right-gutter"`, whose value is `true`, `false` or `auto`); see how `.marrow.typ` already reads `rec.display.context` / `rec.display.backlinks` (~452) for the per-note-override pattern. The project default is the state `_display-right-gutter` (state.typ), published by `rookery()` (`_display-right-gutter.update(display.at("right-gutter"))`, template.typ ~672). Its value is `true`, `false` or `auto`, and `auto` means "split iff the note has margin notes".
- **idea.typ.** A card box gets `data-rookery-gutter: "on"` / `"off"` only when the flag resolves to a bool (`rg -n 'gutter-attrs' core/0.1.1/src/idea.typ`). Mirror that exactly.
- **core.css.**
  - The split rules: the own-card split under horizontal mode, `:root:has([data-rookery="mode"][data-rookery-footnotes="horizontal"]) :is(...)…:has([data-rookery="sidenote"]):not([data-rookery-gutter="off"])` (`rg -n 'data-rookery-gutter="on"\]' core/0.1.1/src/core.css`, ~927, and the rule just above it, ~906). The page body is included in the own-card test, from the minted-pages bird. The split is `padding-right: calc(var(--idea-right-gutter, 0.3333) * 100%)`.
  - The hat: `[data-rookery="tab"]` and `[data-rookery="date"]` rules (~1387-1396), and the tab's corner/stub rules near the `A REAL TOP-LEFT CORNER` comment (~330). Check whether the tab uses negative margins or a width that escapes the card's padding.
- **Demo.** `core/0.1.1/demo/sidenotes` (horizontal project; `content/lib.typ`'s `demo()` holds the shared `rookery.with(...)`). `just check` runs `check.sh` and `geom.sh`, headless Chromium through a `measure()` helper that returns base64 JSON. There are minted pages for `margin-note`, `plain-wide`, `forced-gutter` and `no-gutter`. Minted pages link stylesheets relatively, so file:// works for `demo/sidenotes`.

## Steps

1. **Gutter attribute on the page body.** In `.marrow.typ`, resolve the note's right-gutter flag as `rec.display.at("right-gutter", default: auto)`. If that is `auto`, fall back to `_display-right-gutter.final()`. Emit `data-rookery-gutter: "on"` for `true`, `"off"` for `false`, and nothing for `auto`, on the page-body element. This is one `.final()` read producing an attribute value; the element structure is unchanged. Import `_display-right-gutter` if `.marrow.typ` does not already.
2. **Head and footer follow the body.**
   - In core.css, a `[data-rookery="head"]` that is followed by a SPLIT page body gets the same `padding-right` as the page body. Use `[data-rookery="head"]:has(~ [data-rookery="page-body"]:is(<the page body's split conditions>))`.
   - So does a `[data-rookery="footer"]` preceded by one: `[data-rookery="page-body"]:is(<split conditions>) ~ [data-rookery="footer"]`.
   - Factor the split conditions so they are written once, e.g. with a shared `:is()`. The conditions are:
     - (a) horizontal mode AND the body has a sidenote AND no `data-rookery-gutter="off"`;
     - OR (b) `data-rookery-gutter="on"`.
   - `box-sizing` must match the page body's, so the percentages agree.
3. **Date alignment.** Make the hat's date end at the text column's right edge:
   - on minted pages, step 2 should make this true;
   - on split cards, if the tab escapes the card's content box on the right, clamp it so its right edge is the content box's.

   Do not change the tab's LEFT corner geometry.
4. **Demo.**
   - Give `margin-note` a `created:` date (see how `#idea` takes one, `rg -n 'created' core/0.1.1/src/idea.typ`), and make sure the date displays on its card and minted page. Pass `display-date: true` if that is needed.
   - Set `display-right-gutter: true` project-wide in `content/lib.typ`'s `demo()`. The existing `plain-wide` idea (no notes) then splits, so update the geom assertion that expects `plain-wide` unsplit to use `no-gutter` (`display-right-gutter: false`, which must stay unsplit) and state the new expectation for `plain-wide`.
5. **Assertions** (`geom.sh`, 1px tolerance, 1440×900):
   - (a) On minted `ideas/margin-note.html`, the head's `<h1>` right edge is ≤ the text column's right edge. The text column's right edge is the page body's right edge minus its computed `padding-right`. The same holds for the footer's content box.
   - (b) On that page, the date's right edge equals the text column's right edge.
   - (c) On `index.html`'s `margin-note` card, the date's right edge equals the card's content-box right edge.
   - (d) Minted `ideas/plain-wide.html`'s page body carries `data-rookery-gutter="on"` and computes a non-zero `padding-right`. Minted `ideas/no-gutter.html`'s carries `"off"` and computes `0px`. Add the attribute checks to check.sh as well.

## Non-goals

- No JavaScript.
- No change to vertical mode's layout, or to windows (always vertical, never split).
- Do not change the `<h1>`'s own typography.

## VERIFY

1. `cd core/0.1.1/demo/sidenotes && just check` passes, with both the check.sh and geom.sh OK lines.
2. `cd core/0.1.1/demo/rheo && just check` passes.
3. `cd core/0.1.1/demo/rheo && just check-typst` passes. Point `TYPST_PACKAGE_PATH` at a scratch dir holding `rookery/core/0.1.1 -> <flight>/core/0.1.1`, and do not touch ~/.cache.
4. `rg -n 'data-rookery-gutter' core/0.1.1/.marrow.typ` finds the new emission.