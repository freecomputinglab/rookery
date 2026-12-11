---
id: rkdoc-document-ideas-view-ad1ccc50
short-id: ad
title: Document ideas-view
priority: 3
labels:
- doc-ideas-view
deps:
- blocked-by:rkdoc-document-ideas-body-switch-54a341fa
closed: true
closed-at: 2026-12-11T11:40:33+01:00
---
Documents `#ideas-view`, the new companion to `#ideas` that lets a page declare what it depends on for rheo's incremental rebuilds, and converts this site's own rendering examples to it where they render content.

## Where this work is destined to live

The docs site is `site/` in rookery itself (`/home/lox/code/_tangled/fcl.ohrg.org/rookery`, on Tangled with only `main`), and it builds against this checkout's own packages (`site/rheo.toml`: `[packages.rookery] path = ".."`). So the site always documents the packages in the same commit, and there is no `dev` branch or GitHub resolution to wait for.

## Precondition (human, before this bird flies)

`#ideas-view` already exists in core 0.2.0 (`rg -n 'ideas-view' core/0.2.0/src/data.typ`), so nothing has to land first.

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
     #import "@rookery/core:0.2.0": idea, ideas-view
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
- Every example on the site imports `@rookery/core:0.2.0`. Keep that version in anything you add.
- Do not touch `site/content/concepts.typ` or `site/content/faq.typ` — that is the dependent bird "Explain narrowed rebuilds".

## VERIFY

From the repository root:

```
cd site && rheo compile . --html
rg -n 'ideas-view' site/content/reference.typ site/content/packages/pinboard.typ
```

`rheo compile` succeeds. The `rg` shows hits in both files, at minimum one per site converted in step 2.