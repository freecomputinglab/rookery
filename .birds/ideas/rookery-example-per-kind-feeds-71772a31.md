---
id: rookery-example-per-kind-feeds-71772a31
short-id: '71'
title: Example per-kind feeds
created-at: 2026-12-24T09:52:22+01:00
priority: 1
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-calendar-sources-keep-undated-todos-via-94c5dbe5
- blocked-by:rookery-timeline-view-of-helper-eb450f6e
closed: true
closed-at: 2026-12-26T16:00:49+01:00
---
## Goal

The example site advertises one Atom feed per kind (todos, events, citations, cfps, courses), each sourced with core's `idea-source(kind: ..)`, and one calendar per dated kind (todos, cfps, events) with `idea-source(kind: .., calendar: true)` and `@rheo/feeds`'s `format: "ics"`. This shows that a package's kind determines how its notes are subscribed to, in a reader and in a calendar.

Paths are relative to the project root. Read `CLAUDE.md` "Comment style" first. The example resolves `@rookery/*` from this checkout (`example/rheo.toml`: `[packages.rookery]` `path = ".."`), so edits in this flight are what it compiles.

Preconditions (check each; if any fails, stop and report):
- The kind birds for courses, todos, events, bibtex and cfps have landed: `rg -n 'TODO-KIND|EVENT-KIND|CITATION-KIND|CFP-KIND|COURSE-KIND' --glob '*/src/kind.typ' .` finds all five.
- The converters exist: `rg -nF 'standard: todo-to-jscalendar' todos`, `rg -nF 'standard: event-to-jscalendar' events` and `rg -nF 'cfp-to-jscalendar' cfps` each hit.
- Meetings live in `@rookery/events` (`rg -nF '#let meetings(' packages/events/0.1.0/src` hits) and carry the `meeting` tag; there is no meeting kind.
- `@rheo/feeds` 0.1.3 (the newest published, with `format: "ics"` and `advertise:`) is released: `https://releases.ohrg.org/tangled/fcl.ohrg.org/rheo-packages/feeds-0.1.3/feeds-0.1.3.tar.gz` returns 200 (it did on 2026-12-26).
- Bird 94 has landed: `rg -n 'stamp' packages/core/0.2.2/src/source.typ` hits. Bird eb4 has landed: `rg -n 'timeline-view-of' packages/timeline/0.2.2/src` hits.

## Facts (anchors run at filing; precondition birds may have moved lines)

- `example/content/index.typ` configures feeds in `#configure(feeds: (` (`rg -nF '#configure(feeds: (' example/content`) and imports `@rheo/feeds` there. One feed today is `path: "tags/meeting.xml"`, with `sources: (items(filter: it => "meeting" in it.at("categories", default: ())),)`.
- `example/content/_lib/rookery.typ` is the one place the example names rookery versions. It imports core, timeline and todos with `*`, and names specific symbols from bibtex, meetings, cfps and courses.
- `updated-of` (timeline) and `course-updated` (courses) take a row with `created`, `tags-dict`, `data`, which every `ideas()` row has; pass them as `idea-source(updated: ..)`.
- Build: `cd example && just build` (`rheo compile . --html`).

## Steps

0. `just bump` does not repin `example/`. In `example/content/_lib/rookery.typ` and `example/content/index.typ`, repin every `@rookery/*` import to the versions bird 94's cascade cut: core, bibtex and timeline 0.2.2; search, slipshow, pinboard, todos and cfps 0.2.3; events and courses 0.1.1 (check the newest directory under `packages/<name>/` for each; timeline may already be at 0.2.2 from eb4). The calendar sources below need core 0.2.2's `stamp:`.
1. Repin `@rheo/feeds` in `example/content/index.typ` (at 0.1.1 today) to `0.1.3`.
2. In `example/content/_lib/rookery.typ`, add `EVENT-KIND`, `CITATION-KIND`, `CFP-KIND` and `COURSE-KIND` to the symbol lists of their imports (todos' `TODO-KIND` already arrives through `*`).
3. In `index.typ`, `idea-source` is already imported from core (line 4); import the kind constants from `_lib/rookery.typ`. Replace the meeting feed's source with `idea-source(kind: EVENT-KIND, tagged: "meeting")`, keeping its path. Add Atom feeds `kinds/todo.xml`, `kinds/event.xml`, `kinds/citation.xml`, `kinds/cfp.xml` and `kinds/course.xml` (`updated: course-updated` for courses, `updated-of` for the rest), titled like the existing ones, each with `advertise: false`.
4. Add calendars `calendars/todo.ics`, `calendars/cfp.ics`, `calendars/event.ics` and `calendars/meeting.ics` (the last with `idea-source(kind: EVENT-KIND, tagged: "meeting", calendar: true)`): `feed(path: .., title: .., base-url: "https://example.invalid", format: "ics", content: none, advertise: false, sources: (idea-source(kind: K, calendar: true, stamp: TODAY),))`. Pass `stamp: TODAY` to every calendar source, the meeting one included: the example's todos and cfps carry no `created:` date, and without a stamp their calendars come out empty. `TODAY` is defined in `example/content/_lib/template.typ`; import it into `index.typ` if it is not in scope.
5. Add one short list to `example/readme.md` naming each kind's feed and calendar path.

## Non-goals

- Do not remove the per-course-section feeds.
- Do not edit any package.

## Touches

Touches: example/content/index.typ, example/content/_lib/rookery.typ, example/readme.md

## Verify

1. `cd example && just build` succeeds.
2. `example/build/html/kinds/todo.xml` exists and contains at least one `<entry>` (count with `grep -o '<entry>' FILE | wc -l`; the XML is one line).
3. `example/build/html/calendars/todo.ics` starts with `BEGIN:VCALENDAR` and has at least one `BEGIN:VTODO`, including todos with no `created:` date (the stamp keeps them).
4. The meetings feed still contains every meeting entry it had before (2).
5. `grep -c 'rel="alternate"' example/build/html/index.html` is unchanged from before this bird (the new feeds are unadvertised).

## Note

`_lib/rookery.typ` already imports `COURSE-KIND`. `bibtex`'s `lib.typ` re-exports `CITATION-KIND` (`import "kind.typ": *`) and `events`' `lib.typ` re-exports `EVENT-KIND`.

## Also (found while landing eb4)

- eb4 already repinned `example/content/_lib/rookery.typ`, `index.typ` and `board.typ` to the 0.2.2/0.2.3/0.1.1 versions (mixing core versions makes rheo fail with an asset path collision on `core.css`), so step 0 may find nothing left to do; check and move on.
- `example/content/courses/econ-2-001.json` and `hist-ua-10-001.json` still point `$schema` and `kinds` at `.../rookery/courses/0.1.0/schema.json`; the example now imports courses 0.1.1, whose `schema.json` exists. Repoint both URLs to `0.1.1`.
