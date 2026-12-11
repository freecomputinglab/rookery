---
id: rookery-readmes-match-0-2-0-src-9013c044
short-id: '901'
title: readmes match 0.2.0 src
created-at: 2026-12-11T11:47:26+01:00
priority: 3
labels:
- site-package-docs
deps: []
closed: true
closed-at: 2026-12-11T11:50:30+01:00
---
# Brings each package readme in line with its 0.2.0 source

Writing the docs site's package pages (`site/content/packages/*.typ`) showed that every package readme in rookery
(`/home/lox/code/_tangled/fcl.ohrg.org/rookery`, `<pkg>/0.2.0/readme.md`) contradicts its own `src/` somewhere. The
site pages follow `src/`. The readmes ship inside each release tarball, so they should be right before 0.2.0 is
tagged.

## Goal

No readme states a version, name, argument or behaviour that `src/` contradicts, and no readme links an old version
directory.

## Decisions already made — do not re-derive

- `src/` is the truth. Change the readme, never the source. If a readme claim looks like the intended behaviour and
  `src/` looks like the bug, don't change either: list it in your report.
- The site's package pages were written from `src/` on 2026-12-11. Where a readme and its page disagree, the page is
  usually right, so check it first.
- Prose you write follows the `lachlanify` skill. Keep each readme's structure and only fix what's wrong.

## Fix list (found by the doc workers; confirm each against `src/` before editing)

1. **All readmes:** links to `../../core/0.1.0` become `../../core/0.2.0`. Requirements that say `@rookery/core`
   0.1.0 or 0.6.0, `@rookery/timeline` 0.6.0 or rheo 0.6.0 state the real floor: core and timeline 0.2.0, and the
   rheo version in the package's `typst.toml`, if it declares one. Find them with
   `rg -n '0\.1\.0|0\.6\.0|core/0\.1' */0.2.0/readme.md`.
2. **timeline:** the `history-of` and `timeline-of` examples use `on:`, but `src/` uses `timestamp:`. `upcoming`
   and `upcoming-rows` should be `timeline-upcoming` and `timeline-upcoming-rows`. "`today:` falls back to the
   document date" is wrong because it panics; check `src/when.typ`, and fix the same claim in `src/lib.typ`'s
   header comment if there is one (comment only). "Six custom properties" lists seven. The log key is
   `timeline-log`, not a `date-` prefix.
3. **search:** `body-chars:` (default 1200) no longer exists. `src/` has `body-terms:` (48) and `df-ceiling:` (40)
   on `search-bar`, `search-modal` and `search-index`. The "What it costs" section mentions an old prefix cap;
   check it against `src/`. Check what the `#panel` `sync:` keys actually reserve in `src/panel.typ`.
4. **slipshow:** the tag-surface list is missing the valued key `slip-transition` and the accessors `transition-of`
   and `step-of`, which are in `src/tags.typ`.
5. **bibtex, pinboard:** examples written `#refs.citation(..)` and `#refs.all()` fail on Typst 0.15.1. Write them as
   `#(refs.citation)(..)` and `#(refs.all)()`.
6. **cfps:** the todo arguments (`scheduled:`, `priority:`, `work:`, `estimated:`, `apply:`) belong to `#cfp`, not
   `#venue`. The factory returns `(venue, cfp, cfp-state)`, and `lib.typ` adds `panel`. `real-stage-of` is a
   top-level export. `venue-<kind>` is stamped on `#cfp` notes, and a venue gets only `venue` ("What it owns").
7. **meetings:** `#meeting` also takes `today:`, `created:`, `scheduled:`, `deadline:`, `tags:`, `tag:` and
   `timeline:`, not only `with:` and `on:`. The record is drawn only when `with:` is non-empty. A meeting with
   `on:` but no `with:` is titled "Meeting on <date>". The `src/lib.typ` header comment says five exports, but
   there are seven (comment only).
8. **todos:** "as of 0.6.0", "changed meaning in 0.6.0" and "moved to surface 1 in 0.6.0" in the readme, and
   matching wording in `src/` comments, refer to retired numbering. Reword them to describe the current behaviour
   (rookery's CLAUDE.md "Comment style": comments describe the code as it stands). `#todo-table`'s readme omits
   `visible:`, `noun:`, `haystack:`, `when:` and `render:`. `todos-ready` takes `limit:`.

## Not this bird

The site pages, any `src/` behaviour, and `core/0.1.0/`.

## Verify

```sh
rg -n 'core/0\.1|0\.6\.0|body-chars|refs\.citation\(|refs\.all\(\)' */0.2.0/readme.md   # no hits
rg -n 'as of 0\.6|in 0\.6\.0' todos/0.2.0                                                 # no hits
just check-versions                                                                      # passes
```

Touches: */0.2.0/readme.md, timeline/0.2.0/src/lib.typ, meetings/0.2.0/src/lib.typ, todos/0.2.0/src/ (comments only)