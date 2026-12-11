---
id: rkdoc-document-ideas-view-ad1ccc50
short-id: ad
title: Document ideas-view
priority: 3
labels:
- doc-ideas-view
deps:
- blocked-by:rkdoc-document-ideas-body-switch-54a341fa
closed: false
---
Documents `#ideas-view`, the new companion to `#ideas` that lets a page declare what it depends on for rheo's incremental rebuilds, and converts this site's own rendering examples to it where they render content.

## Where this work is destined to live

This documents an API that exists only on rookery's own `dev` branch (the package repository at `/home/lox/code/_tangled/fcl.ohrg.org/rookery`, GitHub `freecomputinglab/rookery`). The operator's plan is to land this bird's docs edit on a `dev` branch of this repository's `site/` (formerly the rookery.ohrg.org repo) too, so the live, deployed documentation site is unaffected until both sides are ready to publish together. **Do not create or move any branch or bookmark yourself** — that is the operator's own separate step. Just make the file edits described below.

## Precondition (human, before this bird flies)

`#ideas-view` must already be pushed to rookery's `dev` on GitHub (landed by the rookery bird "Add ideas-view", `rookery-add-ideas-view-22184532`). This site resolves `@rookery` from there (`site/rheo.toml`: `[packages.rookery] repo = "https://github.com/freecomputinglab/rookery"`, `branch = "dev"`). If `just build` fails with an unknown-import error naming `ideas-view`, the precondition was not met: stop and report rather than editing `site/rheo.toml` or working around it.

Also depends on the sibling bird "Document ideas body switch" (same file, `site/content/reference.typ`) landing first, so the two docs edits do not collide on the same region of the file.

## Background

`#ideas()` reads the registry and returns an array of rows, but cannot itself declare a ligament dependency — a Typst function cannot both return an array and emit content in one call. `#ideas-view(tagged:, match:, filter:, sort:, index:, values:, body:, fn)` is the function that can: same query as `#ideas()`, but instead of returning the rows directly, it takes a function `fn` (rows -> content), calls it, and returns the callback's content joined with the ligament binds that query implies. Think of it as a VIEW over the ideas, in the database sense: a query plus a presentation, whose dependency the system can record — as against `#ideas()`, which is a plain READ with no such declaration. Use `#ideas-view` wherever you are about to render ideas as part of a page; keep plain `#ideas()` for code that only computes a data structure (a dictionary built for a later join, say) with nothing rendered from it directly.

## Touches

site/content/reference.typ, site/content/packages/pinboard.typ

## Steps

1. Add a new reference entry for `#ideas-view`, directly after the existing `#ideas` reference block (anchor `rg -n '#reference\(<ideas-reference>' site/content/reference.typ`, one hit, line 1173 as of filing — find that block's closing `]` and insert after it). Model its shape on the existing `#ideas` entry: a short intro paragraph, a code example, and an argument table. Cover:
   - The signature: the same six arguments `#ideas` takes (`tagged`, `match`, `filter`, `sort`, `index`, `values`) plus `body` (documented by the sibling bird, landing first in this same file) and a trailing `fn`, a function taking the array of rows and returning content.
   - What it binds, in plain language a reader who has never seen the word "ligament" can still follow: unfiltered, it depends on every idea in the rookery; given `tagged:`, it depends only on ideas carrying those tags (plus every idea's whole corpus is still watched if your query uses `filter:` or `index:`, since those can't be narrowed from the outside); and it always depends on the body of every idea it actually shows you, unless you pass `body: false`.
   - The view-vs-read framing from the Background above: a view is a query plus a presentation; a read is just the query. `#ideas()` is a read; `#ideas-view` is a view.
   - When to reach for which: `#ideas-view` whenever a page is about to render ideas; plain `#ideas()` when you only need the data (a lookup table, a join, a count) and nothing is drawn from the result directly in the same place.
   - A code example in the same style as `#ideas`'s own, e.g.:
     ```typ
     #import "@rookery/core:0.1.1": idea, ideas-view
     #context ideas-view(tagged: "concept", fn: rows => {
       for e in rows [- #link(e.href, e.label)]
     })
     ```
2. Convert this site's own rendering examples to `#ideas-view` where they render content, leaving an example that only computes data as plain `#ideas()`. Re-run `rg -n 'ideas\(' site/content` to reconcile with the sites below:
   - `site/content/reference.typ`, anchor `rg -n 'ideas\(tagged: "note"\).map\(e => idea-row\(' site/content/reference.typ`, one hit, line 676, inside the `#idea-row` reference's example. It renders an `<ul>` of `idea-row(..)` calls — content. Rewrite as `#context ideas-view(tagged: "note", fn: rows => html.elem("ul", rows.map(e => idea-row(...)).join()))`, keeping every argument to `idea-row` exactly as it is today.
   - `site/content/reference.typ`, anchor `rg -n 'ideas\(tagged: "note"\).map\(e => html.elem\(' site/content/reference.typ`, one hit, line 756, inside the `#idea-row-body` reference's example. Same shape, same conversion: wrap in `ideas-view(tagged: "note", fn: rows => ...)`.
   - `site/content/reference.typ`, anchor `rg -n 'for e in ideas\(tagged: "concept"\)' site/content/reference.typ`, one hit, line 1181 — this is inside the `#ideas` reference's OWN example, and it renders a bulleted list of links, which is content. Convert it too, even though it sits inside `#ideas`'s own entry: `#context ideas-view(tagged: "concept", fn: rows => { for e in rows [- #link(e.href, e.label)] })`. Leave the rest of that reference entry (the argument table, the row-field table) untouched — only this one example line changes.
   - `site/content/reference.typ`, anchor `rg -n 'for e in ideas\(index: INDEX\)' site/content/reference.typ`, one hit, around line 1279, inside the `#tag-index` reference's example. Renders content (a list). Convert: `#context ideas-view(index: INDEX, fn: rows => { for e in rows [- #e.kind, due #e.deadline] })`.
   - `site/content/reference.typ`, anchor `rg -n 'for e in ideas\(\) \[- #e.label: #repr' site/content/reference.typ`, one hit, around line 1321, inside the `#tag-data` reference's example. Renders content (a list), and also calls `tag-data()` for the `tags` lookup used inside the loop — keep that call as it is (it is not an `ideas()` call), and only wrap the `ideas()` part: `#context { let tags = tag-data(); ideas-view(fn: rows => { for e in rows [- #e.label: #repr(tags.at(e.id))] }) }`.
   - `site/content/packages/pinboard.typ`, anchor `rg -n 'notes: ideas\(tagged: "outline"\)' site/content/packages/pinboard.typ`, one hit, line 36. This passes `notes:` to `#pinboard` explicitly — exactly the case where the CALLER (this example), not `#pinboard` itself, is responsible for binding. Convert the example to: `#context ideas-view(tagged: "outline", fn: rows => pinboard(id: "outline-board", notes: rows, folded: false))`, and add one sentence near it (the existing prose already explains `notes:` lets a caller narrow the board; add that a caller doing so should query through `#ideas-view` rather than `#ideas()`, for the same incremental-rebuild reason explained on the `#ideas-view` reference page, with a link: `@idea:ideas-view-reference[`#ideas-view`]` — adjust the label to whatever anchor you actually attach to the new entry in step 1).
3. Keep any `#ideas()` example that only computes data, with nothing rendered from the result in that same example, as plain `#ideas()` — none of the sites above are such a case, but if your own re-run of the `rg` turns up a new one that is, leave it.

## Non-goals

- Do not touch the `#ideas` reference's own argument table or row-field table beyond what step 2's third bullet already covers (its one example line).
- Do not convert any example whose `#import` line still names `@rookery/core:0.1.0` to a different package version as a side effect of this bird — that version mismatch (several existing examples import `:0.1.0` while the live site pins `:0.1.1` via `site/rheo.toml`'s `[packages.rookery]`) is a separate, pre-existing inconsistency, out of scope here; if your edits touch an import line, update only `ideas` to `ideas-view` in the name list, not the version.
- Do not touch `site/content/concepts.typ` or `site/content/faq.typ` — that is the dependent bird "Explain narrowed rebuilds".

## VERIFY

From this repository's root:

```
just build
rg -n 'ideas-view' site/content/reference.typ site/content/packages/pinboard.typ
```

`just build` exits 0 (requires the precondition above — if it fails on an unknown import, stop and report). The `rg` shows hits in both files, at minimum one per site converted in step 2.