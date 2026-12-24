---
id: rookery-core-idea-source-for-feeds-51983414
short-id: '519'
title: Core idea source for feeds
created-at: 2026-12-24T10:07:08+01:00
priority: 3
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-core-idea-events-on-the-wire-7522a279
closed: true
closed-at: 2026-12-24T10:37:19+01:00
---
## Goal

Core exports `idea-source(..)`, a `@rheo/feeds` source built directly on `ideas()`. A project then advertises a feed per kind (or per tag, or per any row predicate) with `sources: (idea-source(kind: TODO-KIND),)`, and a calendar feed of a kind with `idea-source(kind: TODO-KIND, calendar: true)`. This is the accessor path that core's own `.marrow.typ` comment and `@rheo/feeds`'s readme both name as primary; the opt-in `<feeds:item>` beacon (`syndicate:`) stays as it is, as the secondary path.

Why a source and not beacon filtering: a beacon carries only strings, so it cannot carry a kind's `standard` output, which an iCalendar feed needs; and a source takes its own `updated:` function, so a site with courses and timeline notes no longer composes one `updated` function for every feed.

Paths are relative to the project root. Edit `core/0.2.1` in place (no release tag). Read `CLAUDE.md` "Comment style" first. Precondition: the bird "Core idea events on the wire" has landed: `rg -nF '#let events(' core/0.2.1/src` and `rg -nF '#let kind(schema, name' core/0.2.1/src` each give one hit. If not, stop and report.

## The source contract (what `@rheo/feeds` calls)

A source is a plain function `cfg => array of entries`. Core does NOT import `@rheo/feeds`. `@rheo/feeds` 0.1.1 `_normalize-entry` reads these entry keys and ignores any other: `title` (str or content, required), `page` (site-root-relative str) or `url`, `published`/`updated` (datetimes; an entry with neither is dropped), `id`, `summary` (str), `categories` (array of str), `select`, `author`. `@rheo/feeds` 0.1.2 (rheo bird "Feeds writes iCalendar", filed in `/home/lox/code/_tangled/fcl.ohrg.org/rheo`) adds `calendar`: a JSCalendar object (`Task`, `Event` or `Group`), read only by `format: "ics"`. Sources run inside `context` (feeds's `emit` calls them there), so calling `ideas()` inside the returned function is legal.

## Facts (anchors run at filing)

- The beacon to stay consistent with: `rg -n --hidden -F '#label("feeds:item")' core/0.2.1/.marrow.typ` (one hit, around line 913). It emits `id: id` (the full registry id, e.g. `idea:alpha`), `title` = the record's `label`, else the slug, `page: page-at.file` (site-root-relative, `ideas/alpha.html`), `published: rec.created`, `updated: upd`, `categories: <tag names>`. Feed readers key entries on `id`, so `idea-source` must produce the SAME `id`, `title` and `page` strings for the same note, or switching a feed over would re-surface every entry.
- `ideas(values: true, ..)` rows (`core/0.2.1/src/data.typ`, the row dict around lines 385-441) carry `name`, `label`, `tags` (names), `page` (`_note-path(id)`: site-root-relative, `none` without rheo), `created`, `data`, `kinds` (after the precondition bird) and, with `values: true`, `tags-dict`.
- `#let idea-key(name) = _pfx() + _norm(name)` (`core/0.2.1/src/urls.typ`, around line 91) rebuilds the full id from a row's `name`.
- `#let _syndicate-updated(cfg, rec)` (`core/0.2.1/src/state.typ`, around line 196) calls a project's `updated` function with `(created:, tags-dict:, data:)`. An `ideas(values: true)` row has all three keys, so the same functions (`updated-of` from timeline, `course-updated` from courses) work unchanged as `idea-source(updated: ..)`.
- Under native `typst compile` (the unit tests) there is no rheo context, so every row's `page` is `none`. Unit tests therefore exercise a pure helper over hand-built rows; the rheo demo or the example site exercises the whole source.

## Steps

1. Create `core/0.2.1/src/source.typ` (header comment) importing `data.typ` (`ideas`) and `urls.typ` (`idea-key`). Define:
   - `#let _idea-entries(rows, kind: none, where: none, updated: none, calendar: false)`, pure. Keep rows where `kind == none or kind.id in row.at("kinds", default: ())`, then `where == none or where(row)`, then `row.page != none and row.created != none`. Map each to `(id: idea-key(row.name), title: <label, else name>, page: row.page, published: row.created, updated: if updated == none { row.created } else { updated(row) }, categories: row.tags)`. With `calendar: true`, add `calendar: kind.standard(row)` and drop the entry when that is `none`.
   - `#let idea-source(kind: none, tagged: none, match: "any", where: none, updated: none, calendar: false) = cfg => _idea-entries(ideas(values: true, tagged: tagged, match: match), kind: kind, where: where, updated: updated, calendar: calendar)`.
   - Asserts, at `idea-source` call time (not inside the closure), each message starting `@rookery/core: idea-source`: `kind` is `none` or a dictionary with string `id`; `where` and `updated` are `none` or functions; `calendar` is a bool; `calendar: true` requires a `kind` whose `standard` is a function.
   - Check `idea-key` against the beacon: if the beacon's `id` is not `idea-key(name)` for the same note, use whatever expression the beacon uses.
2. Add `#import "source.typ": idea-source` to `core/0.2.1/src/lib.typ` beside the `wire.typ` import (export the public name only; `_idea-entries` is for tests, import it by path in the test).
3. Tests in `core/0.2.1/test/units.typ`, over hand-built rows `(name:, label:, tags:, page:, created:, kinds:, tags-dict:, data:)`: a row without `page` is dropped; `kind:` keeps only rows whose `kinds` holds its id; `where:` filters; `updated:` replaces `updated`; `calendar: true` with `kind: (id: "k", tag: "k", standard: row => (uid: row.name))` attaches `calendar: (uid: <name>)`. Panic case `test/panic-idea-source-calendar.typ` for `idea-source(calendar: true)` without a kind, added to `test/panics.sh`.
4. Readme: in `core/0.2.1/readme.md` under `## Atom feeds` (`rg -nF '## Atom feeds' core/0.2.1/readme.md`), add `idea-source` as the recommended source, with a per-kind feed and a calendar feed:
   ```typ
   feed(path: "todos.xml", title: "Todos", base-url: "https://example.com",
     sources: (idea-source(kind: TODO-KIND, updated: updated-of),))
   feed(path: "todos.ics", title: "Todos", base-url: "https://example.com", format: "ics", content: none,
     sources: (idea-source(kind: TODO-KIND, calendar: true),))
   ```
   Say that `items()` over the `syndicate:` beacon still works and is for pages without an accessor, and that `format: "ics"` needs `@rheo/feeds` 0.1.2.

## Non-goals

- Do not change `.marrow.typ`, the beacon or `syndicate:`.
- Do not import `@rheo/feeds` anywhere in core.
- Do not touch the example site (the birds "Example per-kind feeds" and "Example site advertises course section feeds" do).

## Touches

Touches: core/0.2.1/src/source.typ, core/0.2.1/src/lib.typ, core/0.2.1/test/units.typ, core/0.2.1/test/panics.sh, core/0.2.1/test/panic-idea-source-calendar.typ, core/0.2.1/readme.md

## Verify

1. `cd core/0.2.1 && just test` prints "units OK".
2. `cd core/0.2.1 && bash test/panics.sh` exits 0.
3. `cd courses/0.1.0 && just test` succeeds.