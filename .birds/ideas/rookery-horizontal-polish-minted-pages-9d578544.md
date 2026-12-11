---
id: rookery-horizontal-polish-minted-pages-9d578544
short-id: 9d
title: 'Horizontal polish: minted pages, blockquotes, dead links'
priority: 4
labels:
- feat-horizontal-footnotes
deps: []
closed: true
---
Touches: core/0.1.1/.marrow.typ, core/0.1.1/src/core.css, core/0.1.1/demo/sidenotes/content/index.typ, core/0.1.1/demo/sidenotes/check.sh, core/0.1.1/demo/sidenotes/geom.sh

## Goal

Fix three defects in `@rookery/core`'s horizontal footnote mode, all found on the waterline site. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

1. **Minted note pages (`ideas/<slug>.html`) never show margin notes.** `.marrow.typ` renders a note's body FLAT under `<body>`: a `[data-rookery="head"]` div, then the paragraphs, then the Footnotes and References blocks, then the footer. There is NO `[data-rookery="box"]` card, and core.css only shows margin notes, and only splits, inside an "own card" box. On a minted page every margin note stays `display: none`, and no gutter is reserved.
2. **Blockquotes (and lists) break the gutter alignment.** A margin note is a float whose width and negative margin come from `--_g: calc((100% + var(--_inset, 0px)) * f / (1 - f))`, where `100%` is the width of the note's containing block. For a note inside a `<blockquote>` or `<li>`, that block is narrower by the element's left border and padding. The note therefore lands short of, or past, the card's right edge.

   Measured on a waterline page at a 1440px viewport:
   - the card is 201–1225px, and its text column ends at 883px;
   - the site CSS sets `blockquote { width: 100%; padding: 1rem 1rem 1rem 2rem; border-left: 2px … }` without `box-sizing`, so the blockquote spans 201–933px, overflowing the column;
   - the citation note inside it spans 932–1259px, overflowing the card, while a note in a plain paragraph correctly spans 899–1225px.

   In horizontal mode, a blockquote must be exactly as wide as the text column, so that its notes line up with every other note.
3. **Dead links are still styled as links.** In horizontal mode on an own card, the Footnotes and References blocks are hidden. So a footnote marker's `<a href="#fn-B-N">` and a citation's `<a href="#loc-N" role="doc-biblioref">` point at hidden elements, and clicking them does nothing. They still show underline, the link colour, a pointer cursor and a hover highlight, including the coupling rules that highlight a note when its marker is hovered. In horizontal own-card context, none of that should apply: the text reads as plain inline text, the markers keep their superscript numbers, and there is no hover effect in either direction. Inside a window (which is always vertical, with visible blocks), links stay as they are.

## What exists (researched; anchors run from core/0.1.1)

- **Minted-page body.** In `core/0.1.1/.marrow.typ`, after the `_head(` call:
  - `#_footnoted(flat)` (~391) renders the body plus its Footnotes block;
  - `#_refs-block(_own-cited-keys(flat, windows-claim: minted-depth > 1), id: "refs-" + slug)` (~425) renders the References block;
  - then comes the footer block (`data-rookery: "footer"`).

  The page emits the mode marker `html.elem("div", attrs: (data-rookery: "mode", data-rookery-footnotes: footnote-mode, hidden: "hidden"))` (~265).
- **Search dependency.** `@rookery/search`'s `extractNote` (search/0.1.1/src/preview.js) copies every sibling AFTER the head up to the `footer[data-rookery="footer"]`. A single wrapper div in that range is copied whole, so the preview keeps working. Do not change the head or the footer.
- **Mode CSS** in core/0.1.1/src/core.css. Mode-gated selectors start `:root:has([data-rookery="mode"][data-rookery-footnotes="horizontal"])`, sometimes inside `:where(…)`: `rg -n 'data-rookery-footnotes="horizontal"' core/0.1.1/src/core.css`, hits at ~906, ~1702, ~1807, ~1937.
  - The "own card" test is `[data-rookery="box"]:not([data-rookery="box"] *, [data-rookery="window"] *)` plus `:not([data-rookery-gutter="off"])`.
  - The split rule is at ~906.
  - `@property --_inset` is at ~870, with its box/bare values at ~882/885.
  - The `--_g` algebra is at ~1837.
  - The hover coupling rules are `[data-rookery="fn-ref"]:hover + [data-rookery="sidenote"],` / `[data-rookery="sidenote"]:hover {` (~1891) and `[data-rookery="fn-ref"]:has(+ [data-rookery="sidenote"]:hover) a {` (~1896).
- **Demo.** `core/0.1.1/demo/sidenotes`. `check.sh` already opens `build/html/ideas/margin-note.html`, `host-note.html` and `no-gutter.html` (~53). `geom.sh` measures through a `measure()` helper in headless Chromium. `just check` runs both.

## Steps

1. **Minted page wrapper.** In `.marrow.typ`, wrap the `_footnoted(flat)` output AND the `_refs-block(...)` output together in ONE element: `html.elem("div", attrs: (class: _c("page-body"), data-rookery: "page-body"), …)`. It goes after the head and before the footer.
   - Emit it in BOTH modes. Typst output must not depend on the footnote mode, because every mode-dependent difference costs convergence passes on large projects.
   - Keep the comments that explain the two calls, attached to them.
2. **Treat the page body as an own card in CSS.** Everywhere the mode CSS says "own card", accept `[data-rookery="page-body"]` as well as a top-level `[data-rookery="box"]`: margin notes shown, Footnotes/References hidden, the split applied. Use `:is(...)` so no rule is duplicated. `--_inset` on the page body is `0px`, since it has no rule or padding.
3. **Indented containers.**
   - Add a second typed private property `@property --_indent { syntax: "<length>"; inherits: true; initial-value: 0px; }`.
   - Under horizontal mode, inside an own card or page body:
     - `blockquote` gets `box-sizing: border-box; width: auto; max-width: 100%; margin-inline: 0; padding-right: 0; padding-left: 1em; border-left-width: 2px; --_indent: calc(1em + 2px);`. That makes it exactly as wide as the text column, and core PINS its left inset so the gutter algebra knows it. Say that in one comment line. The border's colour and style stay the site's.
     - `li` sets `--_indent` to its list's indent. Force `ul, ol { padding-left: 1.5em; margin-inline: 0 }` in that context, and use `--_indent: 1.5em` on the `li`.
   - Change `--_g` to `calc((100% + var(--_inset, 0px) + var(--_indent, 0px)) * f / (1 - f))`.
   - This depends on `--_indent` resolving at the element that declares it (typed `<length>`), just as `--_inset` does. Keep the existing comment explaining the `@property` typing.
   - Nested lists and nested blockquotes are out of scope; say so in the same comment.
4. **No dead-link styling.** Under horizontal mode, for `[data-rookery="fn-ref"] a` and `a[role="doc-biblioref"]` that are inside an own card or page body AND not inside a `[data-rookery="window"]`: `pointer-events: none; cursor: text; color: inherit; text-decoration: none;`.
   - The footnote marker keeps its superscript size and position, and takes the sidenote-number accent colour so the pairing stays legible. Use the same variable `[data-rookery="sidenote-number"]` uses.
   - Remove the hover coupling rules under horizontal mode. Keep them only if they still serve vertical mode; they don't, because sidenotes are hidden there. So delete them, together with any `:hover` highlight on `[data-rookery="sidenote"]`.
5. **Demo.** In `demo/sidenotes/content/index.typ`, add to the `margin-note` idea (a) a `#quote(block: true)[…]` containing a citation (`@knuth1984`) and a footnote, and (b) a bulleted list item with a footnote. Keep the existing footnote counts that check.sh asserts in step with this, and update the counts.
6. **Assertions.**
   - `check.sh`: minted `ideas/margin-note.html` contains exactly one `data-rookery="page-body"` element, which contains the page's `data-rookery="footnotes"` block.
   - `geom.sh`, on BOTH `index.html`'s `margin-note` card and the minted `ideas/margin-note.html` page body, 1px tolerance:
     - (a) every visible sidenote's right edge equals the card's (or page body's) right edge, including the ones inside the blockquote and the list item;
     - (b) the blockquote's right edge is at most the text column's right edge (the right edge of a plain paragraph in the same card);
     - (c) on the minted page, sidenotes compute to `display: block` and the page body's Footnotes block computes to `none`;
     - (d) a `[data-rookery="fn-ref"] a` computes `pointer-events: none` and `text-decoration-line: none` on the card, and `auto` inside `host-note`'s window.

## Non-goals

- No JavaScript.
- Do not change Typst output in any mode-dependent way.
- Do not touch `@rookery/search`, the minted head or the footer.
- Do not restyle blockquotes in vertical mode.

## VERIFY

1. `cd core/0.1.1/demo/sidenotes && just check` passes, with both the check.sh and geom.sh OK lines.
2. `cd core/0.1.1/demo/rheo && just check` passes.
3. `cd core/0.1.1/demo/rheo && just check-typst` passes. Point `TYPST_PACKAGE_PATH` at a scratch dir holding `rookery/core/0.1.1 -> <flight>/core/0.1.1`, and do not touch ~/.cache.
4. `rg -n 'data-rookery: "page-body"' core/0.1.1/.marrow.typ` finds one hit.

Orchestrator follow-up after landing: rebuild the waterline main site and re-measure `writing/dissertation/chapters/c1/1_what-is-a-unit.html` and `ideas/information-wants-to-be-free.html`.