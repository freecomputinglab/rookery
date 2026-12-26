---
id: rookery-calendar-sources-keep-undated-todos-via-94c5dbe5
short-id: '94'
title: Calendar sources keep undated todos via stamp
created-at: 2026-12-24T20:47:26+01:00
priority: 3
labels:
- fix-idea-source-stamp
deps: []
closed: true
closed-at: 2026-12-26T15:52:09+01:00
---
## Problem

`idea-source(.., calendar: true)` produces an empty calendar for any site whose todos and cfps carry no `created:` date, which is the normal case: `#todo` and `#cfp` do not require one. The cause is one line in `_idea-entries`, which drops every row without a creation date before the calendar branch is reached:

```
rg -n 'row.created == none' packages/core
```

One hit per core version; in `packages/core/0.2.1/src/source.typ` it is line 18, inside `#let _idea-entries(rows, kind: none, where: none, updated: none, calendar: false)`. A real site with 182 todos and 75 cfps, none dated, got zero VTODOs from `idea-source(kind: TODO-KIND, calendar: true)`.

`@rheo/feeds` 0.1.2 (the consumer) drops an entry only when it has neither `published` nor `updated` (its `_normalize-entry`, `if published == none and updated == none`), fills `updated` from `published` when only that is set, and writes the iCalendar `DTSTAMP` from `updated`. So an undated todo can reach a calendar as long as core gives the entry an `updated` date. The fix is in core alone; feeds needs no change.

## Solution

Add a `stamp:` parameter to `idea-source`: a datetime used as the entry's `updated` date when the row has none of its own. A row with no `created` is kept when a date can be found for it, and dropped exactly as today when none can.

Core 0.2.1 is released and is never edited, so this is a core 0.2.2 patch, and the release cascade cuts a new patch of every package that imports core.

## Steps

1. From the project root run `just bump core 0.2.1 0.2.2`. It copies `packages/core/0.2.1` to `packages/core/0.2.2`, cuts `bibtex` and `timeline` 0.2.2, `search`, `slipshow`, `pinboard`, `todos` and `cfps` 0.2.3, `events` and `courses` 0.1.1, repins every `@rookery/` import, and runs `just check-versions`, which must print `OK`. Make every edit below in the NEW directories only.
2. In `packages/core/0.2.2/src/source.typ`, `#let _idea-entries(rows, kind: none, where: none, updated: none, calendar: false)`:
   - add a parameter `stamp: none` after `calendar: false`;
   - replace the line `if row.page == none or row.created == none { continue }` with: skip the row when `row.page == none`; compute `upd` as `updated(row)` when `updated != none`, otherwise `row.created`; when `upd == none`, use `stamp`; skip the row when both `row.created == none` and `upd == none`;
   - in the entry dictionary, keep `published: row.created` (it may now be `none`) and set `updated: upd`.
3. In the same file, `#let idea-source(kind: none, tagged: none, match: "any", where: none, updated: none, calendar: false)`:
   - add `stamp: none` as the last parameter;
   - add an assert next to the other parameter asserts: `stamp == none or type(stamp) == datetime`, message `"@rookery/core: idea-source: `stamp` must be none or a datetime"`;
   - pass `stamp: stamp` through to `_idea-entries`.
   Update the file's header comment (first block, `// rookery — \`idea-source\``) with one sentence on `stamp`.
4. In `packages/core/0.2.2/test/units.typ`, add one case block in the existing `#assert.eq` style, importing `#import "/src/source.typ": _idea-entries`. Build rows by hand as dictionaries with the fields `_idea-entries` reads (`name`, `label`, `page`, `created`, `tags`, `kinds`), and a kind `(id: "t", standard: row => (:))`. Assert:
   - a row with `created: none`, `calendar: true`, `stamp: datetime(year: 2026, month: 12, day: 24)` yields one entry whose `updated` is that datetime and whose `published` is `none`;
   - the same row without `stamp` yields no entry;
   - a row with a `created` date yields an entry whose `updated` equals that `created`, with or without `stamp`.
5. In `packages/core/0.2.2/readme.md`, under the heading `### Idea sources` (`rg -n '### Idea sources' packages/core/0.2.2`), document `stamp:` in two or three sentences: what it is for (undated todos and cfps in a calendar), that it only fills `updated`, and that an Atom feed is unchanged when it is omitted.

## Non-goals

- Do not edit any released directory (`packages/core/0.2.1`, or the 0.2.x / 0.1.0 directories the cascade copied from).
- Do not change behaviour when `stamp` is omitted: every row that is dropped today is still dropped.
- Do not change how titles are chosen (`label`, falling back to the name).
- Do not edit `@rheo/feeds` or anything outside this repository.

## Verify

```
just check-versions
(cd packages/core/0.2.2 && just test)
(cd packages/todos/0.2.3 && just test)
(cd packages/cfps/0.2.3 && just test)
(cd packages/events/0.1.1 && just test)
(cd packages/courses/0.1.1 && just test)
(cd example && just build)
```

All exit 0, and `check-versions` prints `OK` for both of its passes.

## After landing (human)

Release with `just tag-release` (or by hand) in dependency order, core 0.2.2 first. A consuming site then passes `stamp: TODAY` to its calendar `idea-source(..)` calls.

Touches: packages/core/0.2.2/**, packages/bibtex/0.2.2/**, packages/timeline/0.2.2/**, packages/search/0.2.3/**, packages/slipshow/0.2.3/**, packages/pinboard/0.2.3/**, packages/todos/0.2.3/**, packages/cfps/0.2.3/**, packages/events/0.1.1/**, packages/courses/0.1.1/**, example/**