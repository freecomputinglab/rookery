---
id: rookery-example-per-kind-feeds-71772a31
short-id: '71'
title: Example per-kind feeds
created-at: 2026-12-24T09:52:22+01:00
priority: 1
labels:
- feat-idea-kinds
- parked
deps:
- blocked-by:rookery-courses-unpack-record-into-tags-09100a4a
- blocked-by:rookery-todos-kind-d884c820
- blocked-by:rookery-bibtex-kind-and-citation-tags-a09b780e
- blocked-by:rookery-cfps-kinds-f19db50e
- blocked-by:rookery-example-site-advertises-course-section-9c8128d2
- blocked-by:rookery-example-site-uses-feeds-0-1-1-fe2299de
- blocked-by:rookery-core-idea-source-for-feeds-51983414
- blocked-by:rookery-todo-to-jscalendar-task-0422d6d7
- blocked-by:rookery-events-absorb-meetings-e5602ba3
- blocked-by:rookery-event-jscalendar-export-ed5936d0
closed: false
---
## Goal

The example site advertises one Atom feed per kind (todos, events, citations, cfps, courses), each sourced with core's `idea-source(kind: ..)`, and one calendar per dated kind (todos, cfps, events) with `idea-source(kind: .., calendar: true)` and `@rheo/feeds`'s `format: "ics"`. This shows that a package's kind determines how its notes are subscribed to, in a reader and in a calendar.

Paths are relative to the project root. Read `CLAUDE.md` "Comment style" first. The example resolves `@rookery/*` from this checkout (`example/rheo.toml`: `[packages.rookery]` `path = ".."`), so edits in this flight are what it compiles.

Preconditions (check each; if any fails, stop and report):
- The kind birds for courses, todos, events, bibtex and cfps have landed: `rg -n 'TODO-KIND|EVENT-KIND|CITATION-KIND|CFP-KIND|COURSE-KIND' --glob '*/src/kind.typ' .` finds all five.
- The converters exist: `rg -nF 'standard: todo-to-jscalendar' todos`, `rg -nF 'standard: event-to-jscalendar' events` and `rg -nF 'cfp-to-jscalendar' cfps` each hit.
- Meetings live in `@rookery/events` (`rg -nF '#let meetings(' events/0.1.0/src` hits) and carry the `meeting` tag; there is no meeting kind.
- `@rheo/feeds` 0.1.2 is released with `format: "ics"` and `advertise:` (rheo birds "Feeds writes iCalendar" and "Feeds can skip autodiscovery per feed", in `/home/lox/code/_tangled/fcl.ohrg.org/rheo`): `https://releases.ohrg.org/tangled/fcl.ohrg.org/rheo-packages/feeds-0.1.2/feeds-0.1.2.tar.gz` returns 200.

## Facts (anchors run at filing; precondition birds may have moved lines)

- `example/content/index.typ` configures feeds in `#configure(feeds: (` (`rg -nF '#configure(feeds: (' example/content`) and imports `@rheo/feeds` there. One feed today is `path: "tags/meeting.xml"`, with `sources: (items(filter: it => "meeting" in it.at("categories", default: ())),)`.
- `example/content/_lib/rookery.typ` is the one place the example names rookery versions. It imports core, timeline and todos with `*`, and names specific symbols from bibtex, meetings, cfps and courses.
- `updated-of` (timeline) and `course-updated` (courses) take a row with `created`, `tags-dict`, `data`, which every `ideas()` row has; pass them as `idea-source(updated: ..)`.
- Build: `cd example && just build` (`rheo compile . --html`).

## Steps

1. Repin `@rheo/feeds` in `example/content/index.typ` to `0.1.2`.
2. In `example/content/_lib/rookery.typ`, add `EVENT-KIND`, `CITATION-KIND`, `CFP-KIND` and `COURSE-KIND` to the symbol lists of their imports (todos' `TODO-KIND` already arrives through `*`).
3. In `index.typ`, import `idea-source` from `@rookery/core:0.2.1` and the kind constants from `_lib/rookery.typ`. Replace the meeting feed's source with `idea-source(kind: EVENT-KIND, tagged: "meeting")`, keeping its path. Add Atom feeds `kinds/todo.xml`, `kinds/event.xml`, `kinds/citation.xml`, `kinds/cfp.xml` and `kinds/course.xml` (`updated: course-updated` for courses, `updated-of` for the rest), titled like the existing ones, each with `advertise: false`.
4. Add calendars `calendars/todo.ics`, `calendars/cfp.ics`, `calendars/event.ics` and `calendars/meeting.ics` (the last with `idea-source(kind: EVENT-KIND, tagged: "meeting", calendar: true)`): `feed(path: .., title: .., base-url: "https://example.invalid", format: "ics", content: none, advertise: false, sources: (idea-source(kind: K, calendar: true),))`.
5. Add one short list to `example/readme.md` naming each kind's feed and calendar path.

## Non-goals

- Do not remove the per-course-section feeds.
- Do not edit any package.

## Touches

Touches: example/content/index.typ, example/content/_lib/rookery.typ, example/readme.md

## Verify

1. `cd example && just build` succeeds.
2. `example/build/html/kinds/todo.xml` exists and contains at least one `<entry>` (count with `grep -o '<entry>' FILE | wc -l`; the XML is one line).
3. `example/build/html/calendars/todo.ics` starts with `BEGIN:VCALENDAR` and has one `BEGIN:VTODO` per todo with a deadline or schedule in `example/content`.
4. The meetings feed still contains every meeting entry it had before (2).
5. `grep -c 'rel="alternate"' example/build/html/index.html` is unchanged from before this bird (the new feeds are unadvertised).

## Blocked on a release

Needs `@rheo/feeds` 0.1.2 published (`https://releases.ohrg.org/tangled/fcl.ohrg.org/rheo-packages/feeds-0.1.2/feeds-0.1.2.tar.gz` returned 404 on 2026-12-24; only 0.1.0 and 0.1.1 are released). Release it from the rheo repo after its open feeds birds settle, then unpark. Drift found on a dry run: `_lib/rookery.typ` already imports `COURSE-KIND`; check bibtex and events `lib.typ` re-export `CITATION-KIND` and `EVENT-KIND`.
