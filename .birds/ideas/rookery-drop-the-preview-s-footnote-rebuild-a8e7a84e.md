---
id: rookery-drop-the-preview-s-footnote-rebuild-a8e7a84e
short-id: a8
title: Drop the preview's footnote rebuild
priority: 3
labels:
- feat-horizontal-footnotes
deps:
- blocked-by:rookery-make-horizontal-footnotes-a-styling-c50b976d
closed: true
---
Touches: search/0.1.1/src/preview.js, search/0.1.1/test/extractnote.test.mjs

## Goal

Remove `verticalizeNotes` from `@rookery/search`'s preview pane. `@rookery/core` now always emits the bottom Footnotes block and the References div on the html target, in both footnote modes, and decides with CSS whether margin notes or blocks show. The preview wraps the extracted note in `<div data-rookery="window" …>`, and core's CSS already renders a window's content vertically. So the client-side rebuild is now redundant, and would DUPLICATE the Footnotes block. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

## What exists (researched)

- `search/0.1.1/src/preview.js`:
  - `const verticalizeNotes = (inner) => {` (`rg -n 'verticalizeNotes' search/0.1.1/src`, a definition near ~72 and one call inside `extractNote` near ~184);
  - its header comment names core's `_fn-block-html`/`_fn-side` as counterparts.

  It groups `[data-rookery="sidenote"]` spans by block number, builds a Footnotes block, removes citation sidenotes and un-hides References.
- `search/0.1.1/test/extractnote.test.mjs` has four tests for it: horizontal-to-vertical conversion, footnotes before references, a custom css prefix, and a vertical page unchanged. Find them with `rg -n 'test\(' search/0.1.1/test/extractnote.test.mjs`.
- Core's contract after the prerequisite bird "Make horizontal footnotes a styling-only switch":
  - a margin note is `<span data-rookery="sidenote" id="sn-B-N">`, and a citation note carries `data-rookery-cite`;
  - both are hidden by core's CSS inside any `[data-rookery="window"]`, and the Footnotes/References blocks show there.

## Steps

1. Delete `verticalizeNotes`, its call and its header comment from preview.js. Leave `extractNote` otherwise exactly as it was before that function was added.
2. In the test file, delete the four `verticalizeNotes` tests. Add one test: a page with margin-note spans, a Footnotes block and a References div comes out of `extractNote` with all three still present and unchanged (compare `outerHTML` of the body elements), inside the `data-rookery="window"` wrapper.

## Non-goals

- No new CSS here; core's stylesheet handles windows.
- Do not change the fetch, the head lookup or URL rewriting.

## VERIFY

1. `cd search/0.1.1 && just test` passes.
2. `cd search/0.1.1 && just check` passes.
3. `rg -n 'verticalizeNotes' search/0.1.1` finds nothing.