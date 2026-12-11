---
id: rookery-makes-link-row-windows-read-as-windows-9637af73
short-id: '96'
title: Makes link-row windows read as windows
priority: 3
labels:
- window-link-rows
deps: []
closed: true
---
## What

A `#window` with `unfurl: 0` (or one nested past its unfurl budget) renders as a
LINK ROW instead of a transclusion: an `<li data-rookery="page-row">` holding an
optional tab (tag pills and date) and the note's title as an `<a>`. Today only the
title text is clickable and nothing reacts to hover, so a list of these rows reads
as plain links rather than as windows.

Make that row behave like a FOLDED full window:

- hovering anywhere on the row paints the whole row with
  `var(--idea-link-color, rgba(128, 0, 255, 0.12))` — the exact colour a folded
  window's box takes on hover;
- clicking anywhere on the row follows the title link;
- `#window(..., display-background: false)` turns the hover tint off, as it does
  for a full window;
- the row carries the note's tags the same way a full window's root does, so a
  script can filter rows by tag later.

Touches: core/0.1.1/src/permalink.typ, core/0.1.1/src/core.css, core/0.1.1/demo/rheo/check.sh

All paths below are relative to the rookery repository root (the directory holding
`core/`, `search/`, `CLAUDE.md`).

## Background you need

- The link row is built by `_window-link(id, rec, display: (:))` in
  `core/0.1.1/src/permalink.typ`. Find it with
  `rg -n 'let display = _display-final\(display, \("date", "tags"\)\)' core/0.1.1/src`
  (one hit, permalink.typ, ~line 232, first line of the function body) and
  `rg -n 'data-rookery: "page-row"' core/0.1.1/src` (one hit, permalink.typ
  ~line 259, the `html.elem("li", ...)` that builds the row).
- `.marrow.typ` (core/0.1.1/.marrow.typ, `let page-list(rows) = html.elem(`)
  emits the SAME `data-rookery="page-row"` markup for the Context and Backlinks
  lists on minted note pages. Those rows must NOT change. That is why the window's
  row needs a marker attribute of its own (step 1) and every new CSS rule keys on
  that marker, never on `[data-rookery="page-row"]` alone. Do not edit `.marrow.typ`.
- A full window's root puts tag data on itself: find
  `rg -n 'class: win-cls.join' core/0.1.1/src` (transclusion.typ ~line 261, in
  `_window-content`). The helper `_tags-attr(names)` (pure.typ,
  `rg -n 'let _tags-attr' core/0.1.1/src`) returns `(:)` for no tags, else
  `(data-rookery-tags: names.join(" "))`. Tag classes are `_c("tag-" + t)`.
- `display-background: false` on a full window emits `"data-rookery-no-bg": "none"`
  (transclusion.typ, `rg -n '"data-rookery-no-bg": "none"' core/0.1.1/src`).
  `_display-final` (state.typ) resolves the `background` key against document
  state; it defaults to `true`.
- The folded-window hover rule to mirror is in core.css:
  `rg -n 'window-details"\]:not\(\[open\]\)\):hover' core/0.1.1/src/core.css`
  (one hit, ~line 1078).
- The existing row rule: `rg -n '^\[data-rookery="page-row"\] \{' core/0.1.1/src/core.css`
  (one hit, ~line 657), followed by `[data-rookery="page-row"] > [data-rookery="tab"]`
  rules. core.css has NO existing stretched-link pattern; add one fresh.

## Steps

1. In `_window-link`, add `"background"` to the keys passed to `_display-final`
   (so it reads `("date", "tags", "background")`).
2. In the `li` attrs of `_window-link`, add:
   - `data-rookery-window-link: "link"` (always, on this row only);
   - `"data-rookery-no-bg": "none"` only when `display.background` is false;
   - `_tags-attr(...)` over the note's VISIBLE tag names (`_visible-tags` of
     `rec.at("tags", default: (:)).keys()`), merged into the attrs dictionary;
   - the note's tag classes appended to the class string: for each visible tag `t`,
     `_c("tag-" + t)`, space-separated after `_c("page-row")`.
   These tag attributes are emitted regardless of `display.tags` — they are data,
   not visible pills, exactly as on a full window's root.
3. In core.css, next to the existing page-row rules, add:
   ```css
   [data-rookery="page-row"][data-rookery-window-link] {
     position: relative;
     cursor: pointer;
   }
   [data-rookery="page-row"][data-rookery-window-link] > a::after {
     content: "";
     position: absolute;
     inset: 0;
   }
   [data-rookery="page-row"][data-rookery-window-link]:not([data-rookery-no-bg]):hover {
     background-color: var(--idea-link-color, rgba(128, 0, 255, 0.12));
   }
   ```
   Add a short comment above them saying the row answers the pointer the way a
   folded window's box does, and that the marker keeps minted pages' Context and
   Backlinks rows out of it. Follow the repo's comment style (describe the code as
   it stands).
4. In `core/0.1.1/demo/rheo/check.sh`, find the existing link-row check
   (`rg -n 'stable roles for this shape' core/0.1.1/demo/rheo/check.sh`, one hit
   ~line 384) and add, beside it, a check that the page produced by
   `core/0.1.1/demo/rheo/content/sub/deeper/page.typ` (it holds
   `#window("w-outer", unfurl: 0)`) has an `li` carrying
   `data-rookery-window-link`. Use the same `note "..."` failure style the script
   already uses. Find that page's HTML path the same way the neighbouring checks do.

## Do NOT

- Do not change `.marrow.typ`, or any rule that matches `[data-rookery="page-row"]`
  without the marker.
- Do not make the tag pills or date in the row's tab into links or buttons.
- Do not add JavaScript anywhere in core — core ships none, by design.
- Do not touch `core/0.1.0/`.
- Do not change `_window-link`'s paged (non-HTML) branch.

## VERIFY

Run from the rookery repo root:

1. `cd core/0.1.1 && just test` — prints `units OK`.
2. `cd core/0.1.1/demo/rheo && rheo compile . && bash check.sh` — exits 0 with no
   `FAIL:` lines. (The demo reads rookery from the working copy by path, so it sees
   this flight's edits.)
3. `rg -c 'data-rookery-window-link' core/0.1.1/demo/rheo/build/html -g '*.html'`
   reports at least one file.
4. `rg -n 'data-rookery-window-link' core/0.1.1/.marrow.typ` prints nothing.