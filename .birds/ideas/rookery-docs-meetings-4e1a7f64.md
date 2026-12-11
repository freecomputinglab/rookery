---
id: rookery-docs-meetings-4e1a7f64
short-id: 4e
title: 'docs: meetings'
created-at: 2026-12-11T11:11:50+01:00
priority: 3
labels:
- site-package-docs
deps:
- blocked-by:rookery-site-on-tangled-0-2-0-08ebe158
closed: true
closed-at: 2026-12-11T11:42:44+01:00
---
# Documents `@rookery/meetings` fully on the docs site

The docs site's page for `@rookery/meetings` (`site/content/packages/meetings.typ`, in `/home/lox/code/_tangled/fcl.ohrg.org/rookery`)
shows only a first example. The package's own readme (`meetings/0.2.0/readme.md`) and `src/lib.typ` document much more surface,
and a reader of the site can't find it. Rookery restarted at 0.2.0, so the site is the place where the 0.2.0 surface
is explained.

## Goal

The page explains everything a user of `@rookery/meetings` can call or configure, as the site's own prose with runnable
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

Read `meetings/0.2.0/readme.md` (about 270 lines) and `meetings/0.2.0/src/lib.typ`. The page covers
`#meeting`, the factory and "Binding a page tag". Add sections for:

1. **`with:`, `on:` and `today:`**: there is no clock, so `today:` is explicit.
2. **The record, and where it goes**: what a meeting writes to its tags.
3. **Arguments `#meeting` passes through**: `created:`, `deadline:`, `scheduled:`, `tags:`, `timeline:`.
4. **Readers**: `meeting-with-of`, `occurred-of`, and the exported key and stage constants.
5. **Styling**: the CSS classes the readme lists.

## Not this bird

- Other packages' pages, `site/content/packages/index.typ`, and the core reference (`reference.typ`).
- Changing any package's source code. If the readme and `src/` disagree, document `src/` and report the
  disagreement.

## Verify

```sh
cd site && rheo compile . --html          # succeeds, no errors
for f in meeting-with-of occurred-of 'on:' 'today:'; do rg -q -F "$f" site/content/packages/meetings.typ || echo "missing $f"; done   # prints nothing
```

Then open `site/build/html/packages/meetings.html` and check that each new section renders, with examples
showing as code blocks.

Touches: site/content/packages/meetings.typ