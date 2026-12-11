---
id: rookery-search-previews-show-footnotes-8b1af54c
short-id: '8'
title: Search previews show footnotes vertically
priority: 3
labels:
- feat-horizontal-footnotes
deps: []
closed: true
---
Touches: search/0.1.1/src/preview.js, search/0.1.1/test/extractnote.test.mjs

## Goal

`@rookery/search`'s preview pane shows a note's body fetched from its minted page. When that page was built in `@rookery/core`'s horizontal footnote mode, the preview must render the footnotes and citations VERTICALLY: a Footnotes list and a visible References block at the bottom of the preview, never margin notes. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

The preview is a narrow pane with no right gutter, so margin notes cannot work there. The transformation happens client-side in `extractNote`.

## What horizontal-mode markup looks like (the contract, from `@rookery/core:0.1.1`)

In a minted page built with `footnotes: "horizontal"`:

- Each footnote marker is immediately followed by its margin note:

  ```
  <sup class="<p>-fn-ref" id="fnref-B-N" data-rookery="fn-ref"><a href="#fn-B-N">N</a></sup><span class="<p>-sidenote" id="fn-B-N" data-rookery="sidenote"><span class="<p>-sidenote-number" data-rookery="sidenote-number">N</span> BODY</span>
  ```

  Here `<p>` is the project's css prefix (default `idea`), B is a block number, and N counts from 1.
- Each citation is followed by `<span class="<p>-sidenote <p>-sidenote-cite" data-rookery="sidenote" data-rookery-cite="cite">FULL REFERENCE</span>`, which has no id.
- The References block is still emitted, but hidden: `<div class="<p>-references" data-rookery="references" hidden="hidden">…</div>`.
- In vertical mode there are no sidenote spans. Instead there is a block, which the conversion must reproduce exactly (it is what core.css styles):

  ```
  <div class="<p>-footnotes" data-rookery="footnotes"><h4 class="<p>-footnotes-title" data-rookery="footnotes-title">Footnotes</h4><ol class="<p>-footnote-list" data-rookery="footnote-list"><li class="<p>-footnote" id="fn-B-N" data-rookery="footnote"><a class="<p>-fn-backlink" href="#fnref-B-N" data-rookery="fn-backlink">^</a> BODY</li>…</ol></div>
  ```

  It sits after the body content and BEFORE the References div.

## What exists (researched)

- `export const extractNote = (doc, pageUrl) => {` in search/0.1.1/src/preview.js (`rg -n 'export const extractNote' search/0.1.1/src`, one hit, ~66):
  - it builds `<div class="idea-window idea-window-plain" data-rookery="window">` → `<div class="idea-window-body" data-rookery="window-body">`;
  - it imports the minted page's elements between the head and the footer;
  - it removes `<script>`s and absolutizes `href`/`src` (skipping `#` fragments).
- Tests: `search/0.1.1/test/extractnote.test.mjs` uses `node:test` with linkedom (`parseHTML`, `DOMParser`) and imports `extractNote` from `./internal.mjs`. Run with `cd search/0.1.1 && just test` (which is `node --test test/*.test.mjs`). `just check` also builds and runs the parity script.
- The file-header comment style: see the repo CLAUDE.md "Comment style".

## Steps

1. In preview.js, add `const verticalizeNotes = (inner) => { … }` and call it from `extractNote` right after the script removal. It works on `inner` (the window-body), and handles each margin-note GROUP separately.

   A group is the set of footnote sidenotes that share a block number B, parsed from their `id` (`fn-B-N`). A page normally has one group. Block B's notes are gathered in document order.

   For each group:
   - Remove every `[data-rookery="sidenote"]:not([data-rookery-cite])` span in it, keeping its body: its child nodes minus the `[data-rookery="sidenote-number"]` span and the one following space.
   - Build the vertical Footnotes block above from those bodies. The ids `fn-B-N` move to the new `<li>` elements, and the backlinks are `#fnref-B-N`. The existing `<sup>` markers keep their `href="#fn-B-N"`.
   - Derive the prefix `<p>` from the first sidenote's class: strip the trailing `-sidenote`, and default to `idea`.
   - Insert the block immediately before the first `[data-rookery="references"]` that follows the group's last marker in document order. If there is none, append it at the end of `inner`.
2. Remove every `[data-rookery="sidenote"][data-rookery-cite]` span. The inline citation marker before it stays.
3. Remove the `hidden` attribute from every `[data-rookery="references"]` in `inner`.
4. A page with no sidenote spans (a vertical-mode page) must come out byte-identical to today. Add a header comment stating the contract with core's markup in one or two sentences, naming `@rookery/core`'s `_fn-block-html` and `_fn-side` (in core/0.1.1/src/state.typ) as the counterparts.
5. Tests, in `search/0.1.1/test/extractnote.test.mjs`:
   - (a) A horizontal page with two footnotes and one citation: no `data-rookery="sidenote"` remains, a `data-rookery="footnotes"` block has two `<li>`s with ids `fn-1-1`/`fn-1-2` whose text is the bodies without the numbers, and the references div has no `hidden` attribute.
   - (b) The footnotes block precedes the references div.
   - (c) A custom prefix (`note-sidenote` class) produces `note-footnotes`, `note-footnote-list` and so on.
   - (d) A vertical page is unchanged: compare `outerHTML` before and after for a fixture with an existing footnotes block.

## Non-goals

- Do not change `@rookery/core`.
- Do not change the preview's fetch, memoisation, head lookup or URL rewriting.
- No CSS-only approach, and no new CSS.

## VERIFY

1. `cd search/0.1.1 && just test` passes, including the four new tests.
2. `cd search/0.1.1 && just check` passes (build, unit suite, parity).
3. `rg -n 'verticalizeNotes' search/0.1.1/src/preview.js` finds the definition and its call.