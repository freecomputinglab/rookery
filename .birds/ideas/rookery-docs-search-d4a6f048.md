---
id: rookery-docs-search-d4a6f048
short-id: d4
title: 'docs: search'
created-at: 2026-12-11T11:11:50+01:00
priority: 3
labels:
- site-package-docs
deps:
- blocked-by:rookery-site-on-tangled-0-2-0-08ebe158
closed: true
closed-at: 2026-12-11T11:40:44+01:00
---
# Documents `@rookery/search` fully on the docs site

The docs site's page for `@rookery/search` (`site/content/packages/search.typ`, in `/home/lox/code/_tangled/fcl.ohrg.org/rookery`)
shows only a first example. The package's own readme (`search/0.2.0/readme.md`) and `src/lib.typ` document much more surface,
and a reader of the site can't find it. Rookery restarted at 0.2.0, so the site is the place where the 0.2.0 surface
is explained.

## Goal

The page explains everything a user of `@rookery/search` can call or configure, as the site's own prose with runnable
examples, and the site builds.

## Decisions already made — do not re-derive

- **Load the `lachlanify` skill and write every sentence of prose in that voice.** Keep to the site's register:
  short declarative sentences, second person where the page already addresses the reader, and present tense.
  Explain why before how where the readme does. Don't paste the readme: rewrite it for the page.
- Imports in examples are `@rookery/<pkg>:0.2.0` and `@rookery/core:0.2.0`. Copy the import shape the page already
  uses.
- Structure: the page keeps its single opening `#idea(<rookery-…>, tag: "package", …)[…]` (an earlier bird changes
  the tag from `alpha-package` to `package`). Add `== ` sections inside it, as the existing `== ` sections do. Order
  them from the common case to the edge cases.
- Every code block must compile as written, against this checkout. Build the site to prove it (Verify).
- A parameter list may be a Typst table if the page needs one. Check whether `site/content/reference.typ` already
  has a table idiom (`rg -n 'table\(' site/content/reference.typ`) and copy it rather than inventing one.
- Internal helpers that the readme doesn't present as public stay undocumented.

## Before this

The bird "site on tangled 0.2.0" (`rookery-site-on-tangled-0-2-0-08ebe158`) must have landed, since it rewrites
line 6 of every package page. `bd status rookery-site-on-tangled-0-2-0-08ebe158` should print `retired`.

## What to add

Read `search/0.2.0/readme.md` (about 1900 lines) and `search/0.2.0/src/lib.typ`. The page has only the
`search-bar` and `filter-panel` basics and "Scoping searches". Add sections for:

1. **The search modal**: `search-modal`, with `trigger:` and `trigger-label:`.
2. **What the bar and modal search**: `body-search:` (and `false`), `body-terms:`, `df-ceiling:`, `match:`, `mode:`,
   `class:`, and the compressed corpus, at the level the readme explains it to users.
3. **The tag query grammar**: the readme's section on `tags:` / `match:` queries, with examples.
4. **`#panel`**: `rows:`, `facets:`, `facet-rows:`, `multi:`, `union:`, `sort:`, `descending:`, `render:`,
   `row-class:`, `haystack:`, `noun:`, `empty:`, `visible:`.
5. **`#filter-panel` in full**: `pills:`, `chip-pills:`, `chips:`, `tag-display:`, `tag-filter:`, `visible:`,
   `pill-match:`, `order:`, `body-index:`, `haystack:`, `noun:`, `empty:`, `render:`, `rows:`.
6. **URL `sync:`**: what it persists and how, as shared by the bar, the panel and the filter panel.
7. **Keyboard controls**.
8. **Search indices**: `search-index` and `search-ideas`, only if the readme presents them as public.

Also fold the readme's changelog: `search/0.2.0/readme.md` has a `## 0.1.0` heading (anchor `## 0.1.0`). Retitle
it `## 0.2.0`, and merge it into any existing `## 0.2.0` section, so the readme describes the 0.2.0 release with no
0.1.x section. Keep the entries' content.

## Not this bird

- Other packages' pages, `site/content/packages/index.typ`, and the core reference (`reference.typ`).
- Changing any package's source code. If the readme and `src/` disagree, document `src/` and report the
  disagreement.

## Verify

```sh
cd site && rheo compile . --html          # succeeds, no errors
rg -n '^## 0\.1' search/0.2.0/readme.md        # no hits
for f in search-modal panel filter-panel sync: body-search df-ceiling; do rg -q -F "$f" site/content/packages/search.typ || echo "missing $f"; done   # prints nothing
```

Then open `site/build/html/packages/search.html` and check that each new section renders, with examples
showing as code blocks.

Touches: site/content/packages/search.typ, search/0.2.0/readme.md