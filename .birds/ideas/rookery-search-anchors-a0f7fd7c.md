---
id: rookery-search-anchors-a0f7fd7c
short-id: a0
title: search anchors
created-at: 2026-12-08T19:26:22+01:00
priority: 3
labels:
- feat-search-anchors
deps: []
closed: true
closed-at: 2026-12-08T20:09:21+01:00
---
Touches: search/0.1.1/.marrow.typ, search/0.1.1/src/corpus.typ, search/0.1.1/src/preview.js, search/0.1.1/test/extractnote.test.mjs

## Goal

`@rookery/search` finds ideas in a project built with `rookery.with(standalone-pages: false)`.
In such a project no idea gets a minted page of its own. Search should link each idea at its
anchor on the page that defines it (`<page>.html#idea:<slug>`), and the preview pane should
show that one idea from that page.

Today such a project's search finds nothing. Both index paths keep only ideas that have a
minted page:
- asset mode: `search/0.1.1/.marrow.typ`, anchor
  `rg -n --hidden 'filter\(e => e.page != none\)' search` (one hit, .marrow.typ:57);
- inline mode: `search/0.1.1/src/corpus.typ`, anchor
  `rg -n 'filter\(e => e.href != none\)' search` (one hit, corpus.typ:295, in `#let search-index`).

The motivating consumer is bower (`/home/lox/code/_fcl/bower`), which builds books with
`standalone-pages: false`. It wants rookery's search modal in its site header.

`.marrow.typ` is a dotfile: `rg` needs `--hidden` to search it.

## What is already known (pre-researched)

- Every `ideas()` / `search-ideas` row carries `origin`. It is the handle of the page (rheo
  vertebra) the `#idea` was written on, or `none` outside rheo. It is set in
  `core/0.1.1/src/idea.typ` (anchor `rg -n 'let origin = if type\(resolved-handle\) == str' core`)
  and copied into rows in `core/0.1.1/src/data.typ` (anchor `rg -n 'origin: rec.at\("origin"' core`).
  `page` (site-root path) and `href` (depth-relative) are `none` when no page is minted.
- The idea's heading element in the defining page has `id` equal to the raw label string,
  e.g. `idea:foo`, untransformed (`core/0.1.1/src/idea.typ`, anchor
  `rg -n 'attrs: \(id: id, class: cls.join' core`). Because of the colon, look it up with
  `getElementById`, never `querySelector('#…')`.
- A handle maps to an output file by replacing every `:` with `/` and appending `.html`
  (`core/0.1.1/src/outline.typ`, `_page-href`, anchor
  `rg -n 'handle.replace\(":", "/"\) \+ "."' core`). That is site-root form. The depth-relative
  form prefixes the current page's `../` chain, which search already computes for itself in
  `src/base.typ` (`_page-base()`).
- `src/island.js` (`loadIndex`, anchor `rg -n 'href: base \+ row.href' search`) joins the
  asset rows' site-root `href` onto the page's base prefix by string concatenation, and
  `src/row.js` renders `a.href = hit.href`. A `#fragment` passes through both unchanged.
- `src/preview.js` `extractNote` (anchor `rg -n "h1.idea, h1\[data-rookery=" search`) takes the
  FIRST `h1.idea` in the fetched document, then its following siblings up to the idea footer.
  `fetchNote(href)` (anchor `rg -n 'export const fetchNote' search`) memoises per full href and
  ignores the fragment. On a page holding many ideas it would show the wrong idea.

## Steps

All paths are relative to `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

1. **Site-root fallback in the marrow.** In `search/0.1.1/.marrow.typ`, compute each row's
   path as its `page` when that is set, and otherwise, when `origin` is a string, as
   `origin.replace(":", "/") + ".html#" + id`. `id` is the row's `id` field, the full label
   string such as `idea:foo`. Rows with neither stay out. Apply this at the anchor filter
   (line 57) and where `page: e.page` is stored (anchor `rg -n --hidden 'page: e.page,' search`), so
   the asset's `href` and the cached rows corpus.typ reads (`prefix + r.page`) both carry it.
   Update the comment above the filter, which says `page` is "defined exactly when a note has
   a minted page", to describe the fallback.

2. **Depth-relative fallback inline.** In `search/0.1.1/src/corpus.typ` at the `e.href != none`
   filter, keep rows whose `href` is set as they are. Give a row whose `href` is `none` but
   whose `origin` is a string the href `<this page's base prefix> + origin.replace(":", "/") +
   ".html#" + e.id`. Use the prefix this file already gets from `_page-base()` for the asset
   pointer. Drop rows with neither.

3. **Preview by fragment.** In `search/0.1.1/src/preview.js`:
   - `fetchNote(href)`: memoise the fetched, parsed document per page URL with the fragment
     removed, so two ideas on one page cost one fetch. Pass the decoded fragment, or `null`,
     to `extractNote`.
   - `extractNote(doc, pageUrl, id)`: if `id` is given, find `doc.getElementById(id)`. If that
     element is inside a `[data-rookery="idea"]` card, extract from the card. Otherwise take
     the element as the head and walk its following siblings, stopping at the idea footer
     (the existing stop condition) OR at the next `h1`–`h6` of the same or a higher level than
     the head. If `id` is not given, or the element is not found, keep today's behaviour
     exactly.
   - Keep the relative `href`/`src` rebasing against `pageUrl`, unchanged.

4. **Tests.** Extend `search/0.1.1/test/extractnote.test.mjs` with a chapter-page fixture
   holding two sibling ideas, `idea:a` and `idea:b`, as `h2` heads, each with a body
   paragraph. Assert that the id `idea:b` extracts only b's paragraph and that no id gives
   today's result. Add an assertion for the fallback href shape wherever `test/units.typ` or
   the existing JS tests already check row fields. If neither covers rows, add a units.typ
   check that a row with `origin: "book"` and no page yields `book.html#idea:x`.

## Not to do

- Do not change `@rookery/core`. `origin` is already in every row.
- Do not change behaviour for projects with minted pages. Their rows must be byte-identical.
- Do not change `island.js` or `row.js`; the fragment already passes through them.

## Verify

From `/home/lox/code/_tangled/fcl.ohrg.org/rookery/search/0.1.1`:

1. `just check` passes (build, unit tests, parity).
2. `node --test test/extractnote.test.mjs` passes, including the new fragment cases.
3. From `search/0.1.1/demo/rheo`: `just check` passes. The minted-page demo is unchanged.

Human follow-up after landing, not part of this flight: once bower's header bird has
landed, run `just book` in `/home/lox/code/_fcl/bower` (it builds against this checkout with
`--rookery-path`), open `target/book/build/html/index.html`, press Ctrl K, type a twig title,
and confirm the result opens that twig's place in the book and the preview shows that twig.