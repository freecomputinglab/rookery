---
id: rkdoc-document-ideas-body-switch-54a341fa
short-id: '54'
title: Document ideas body switch
priority: 3
labels:
- doc-ideas-view
deps: []
closed: false
---
Documents the `body:` argument on `@rookery/core`'s `#ideas()`, in this site's own reference page, so a reader of rookery's docs learns that a row can be fetched without its body and why that matters.

## Where this work is destined to live

This change describes an API that exists only on rookery's own `dev` branch (the package repository at `/home/lox/code/_tangled/fcl.ohrg.org/rookery`, GitHub `freecomputinglab/rookery`), not yet on its `main`. The operator's plan is to land this bird's docs edit on a `dev` branch of this repository's `site/` (formerly the rookery.ohrg.org repo) as well, so the live, deployed documentation site is unaffected until both sides are ready to publish together. **Do not create or move any branch or bookmark yourself** — that is the operator's own step, separate from this bird. Just make the file edit described below; which branch it ends up committed to is decided outside this bird.

## Precondition (human, before this bird flies)

This site resolves `@rookery` from GitHub (`site/rheo.toml`: `[packages.rookery] repo = "https://github.com/freecomputinglab/rookery"`, `branch = "dev"` — confirmed with `rg -n -A2 '\[packages.rookery\]' site/rheo.toml`, one hit). The `body:` argument this bird documents must already be on that branch, pushed, before this bird is flown — it is added by the rookery bird "Add ideas-view" (`rookery-add-ideas-view-22184532`, in the rookery repository), which also adds `ideas-view` (documented by a separate, dependent bird). If `just build` fails because `body:` is an unrecognized argument to `#ideas()`, rookery's `dev` has not been pushed yet with that change: stop and report, rather than editing `site/rheo.toml` to point somewhere else.

## Goal

The `#ideas` reference entry currently documents six arguments (`tagged`, `match`, `filter`, `sort`, `index`, `values`) and says nothing about whether a row carries its body. Add a seventh: `body:` (type #type-bool, default `true`); `body: false` omits the `body` field from every returned row. Say plainly why this matters once a page lists ideas through `ideas-view` (documented by the companion bird): a page that never reads `body:` off its rows can pass `body: false` and stop depending on every note's prose, which is what keeps it from being needlessly recompiled by rheo's narrowed rebuilds whenever any note's wording changes elsewhere in the corpus.

## Touches

site/content/reference.typ

## Steps

1. In `site/content/reference.typ`, inside `#reference(<ideas-reference>, title: [`#ideas`])[` (anchor `rg -n '#reference\(<ideas-reference>' site/content/reference.typ`, one hit, line 1173), find the existing argument table (anchor `rg -n '\[`values`\],' site/content/reference.typ`, one hit, inside that same reference block, a few lines below the `values` row). Add one more row, after `values` and before the table's closing `)`:
   ```typ
   [`body`],
   [#type-bool],
   [Whether each row carries a `body` field. On by default. `false` omits it, so a reader of the row cannot depend on a note's prose at all — the field is absent rather than present-and-empty, the same discipline `values` already documents for `tags-dict`.],
   ```
2. Immediately after that same table (still inside the `#ideas` reference block, before its closing `]`), add one short paragraph: a page that renders ideas without ever reading their bodies should pass `body: false`, because it is the one way a page is allowed to stop depending on every note's wording — useful together with `#ideas-view`, documented separately (the companion reference entry a dependent bird adds), which is what actually lets a page declare that narrowed dependency to rheo.
3. Do not touch the ten-field row table lower in the same reference block (the one listing `id`/`name`/`title`/.../`page`) beyond what step 1 and 2 already describe — that table documents a ROW's shape; `body:`'s own argument-level documentation belongs in the argument table above it, which is what step 1 edits.

Write in the site's existing register: short declarative sentences, second person, present tense, matching the surrounding entries' own style.

## Non-goals

- Do not document `ideas-view` itself here — that is the dependent bird "Document ideas-view", which edits the same file afterward.
- Do not touch any other reference entry, concept, or FAQ page.
- Do not change the code example immediately below the argument table (the `#import "@rookery/core:0.1.0": ideas` / `#context { for e in ideas(tagged: "concept") ... }` block) — that example shows the base function with no `body:` argument, which stays correct; the dependent bird is the one that touches examples that need `ideas-view`.

## VERIFY

From this repository's root:

```
just build
rg -n '`body`\],' site/content/reference.typ
rg -n 'absent rather than present-and-empty' site/content/reference.typ
```

`just build` exits 0 (this requires rookery's `dev` to already carry `body:` — if it fails on an unrecognized-argument error from `#ideas()`, the precondition above was not met; stop and report rather than editing anything further). The first `rg` finds the new argument row. The second finds the sentence from step 1's own wording, confirming the row's description landed (adjust the exact phrase searched for if you wrote it differently, since the words themselves are yours to choose — the point is that some trace of the new row's explanation is present).