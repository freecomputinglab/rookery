---
id: rookery-docs-timeline-21f5dcb4
short-id: 21f
title: 'docs: timeline'
created-at: 2026-12-11T11:11:50+01:00
priority: 3
labels:
- site-package-docs
deps:
- blocked-by:rookery-site-on-tangled-0-2-0-08ebe158
closed: true
closed-at: 2026-12-11T11:40:24+01:00
---
# Documents `@rookery/timeline` fully on the docs site

The docs site's page for `@rookery/timeline` (`site/content/packages/timeline.typ`, in `/home/lox/code/_tangled/fcl.ohrg.org/rookery`)
shows only a first example. The package's own readme (`timeline/0.2.0/readme.md`) and `src/lib.typ` document much more surface,
and a reader of the site can't find it. Rookery restarted at 0.2.0, so the site is the place where the 0.2.0 surface
is explained.

## Goal

The page explains everything a user of `@rookery/timeline` can call or configure, as the site's own prose with runnable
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

Read `timeline/0.2.0/readme.md` (about 920 lines) and `timeline/0.2.0/src/lib.typ`. The page covers
`timeline-tags`, `timeline-view` and the `dated` skin. Add sections for:

1. **The log**: how stages, the reserved `scheduled` / `deadline` / `closed`, and dictionary stages with
   `timestamp:` / `note:` work, as far as the existing intro doesn't already say it.
2. **Ladders**: `stage-ladder`, `assert-ladder`, `stage-matches`, `rung`, `next-stage`, `is-settled`, and family
   rungs (`review-*`).
3. **Readers and predicates**: `timeline-of`, `stage-date`, `deadline-of`, `scheduled-of`, `entered-of`,
   `created-of`, `updated-of`, `history-of`, `has-stage`; `is-overdue`, `is-upcoming`, `is-scheduled-now`,
   `stage-of`, `stage-on`, `next-of`; `days-until`, `days-in-flight`, `days-at-stage`, `countdown`. A table is fine
   here.
4. **`#timeline-view` in full**: `today:`, `ladder:`, `attrs:`, `timed:`.
5. **`#timeline-upcoming` and `timeline-upcoming-rows`**: `stage:`, `show-countdown:`, `name-from:`, `within:`,
   `limit:`, `filter:`, `empty:`.
6. **Styling**.

Also fold the readme's changelog: the heading `## 0.1.0 — renamed from @rookery/core-dates` (anchor
`## 0.1.0 — renamed`). Retitle it under `## 0.2.0`, and merge it into any existing `## 0.2.0` section, keeping the
content.

## Not this bird

- Other packages' pages, `site/content/packages/index.typ`, and the core reference (`reference.typ`).
- Changing any package's source code. If the readme and `src/` disagree, document `src/` and report the
  disagreement.

## Verify

```sh
cd site && rheo compile . --html          # succeeds, no errors
rg -n '^## 0\.1' timeline/0.2.0/readme.md     # no hits
for f in timeline-upcoming stage-ladder is-overdue countdown 'within:'; do rg -q -F "$f" site/content/packages/timeline.typ || echo "missing $f"; done   # prints nothing
```

Then open `site/build/html/packages/timeline.html` and check that each new section renders, with examples
showing as code blocks.

Touches: site/content/packages/timeline.typ, timeline/0.2.0/readme.md