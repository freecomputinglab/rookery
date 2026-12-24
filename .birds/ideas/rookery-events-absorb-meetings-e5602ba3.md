---
id: rookery-events-absorb-meetings-e5602ba3
short-id: e5
title: Events absorb meetings
created-at: 2026-12-24T10:28:16+01:00
priority: 2
labels:
- feat-events
- human
deps:
- blocked-by:rookery-events-package-and-kind-7b2b02cb
closed: true
closed-at: 2026-12-24T12:38:01+01:00
---
A meeting is an event with people attached, yet it lives in a package of its own, `@rookery/meetings`, with its own way of saying when (an `occurred` timeline entry written by `on:`) and who (a `meeting-with` tag). Once `@rookery/events` exists, that is a second, weaker encoding of the same facts: no duration, no place, no recurrence, and a date stored in a log rather than as the event's start. This bird folds meetings into events and retires `@rookery/meetings`.

## Solution

`@rookery/events` gains `meetings(..names, today:)` and `meeting`, with the call shape `@rookery/meetings` has today (`meetings/0.2.1/src/lib.typ`, factory at `#let meetings(..names, today: none) = {`, ~line 119; `#let meeting = meetings()`, ~268), minted through `timed(idea)`:

- **Kind.** A meeting is kind `event` (`EVENT-KIND`) and carries the presence tag `meeting` (`MEETING-KEY`, exported from events), which feeds, pills and waterline (`template.typ:1656`, `MEETING-KEY in tags`) filter on. There is no separate meeting kind; its JSCalendar form is the event kind's `Event`.
- **When.** `on:` becomes the event tag's `start` (decided: no `occurred` entry is written; storing the date twice is what tags-as-primitive rules out). `on:` with a date gives an all-day event; with a time, a pinpoint. `duration:`, `zone:`, `where:` and `repeat:` pass through to the event tag, so a meeting can finally say "16:00 for an hour in Room 201". `created:` defaults to `on:`, as `resolved-created` does today (~246).
- **Who.** `with:` becomes the event tag's `who` (decided: `meeting-with` is dropped). Normalize references the way `_who(with)` does (~68). The "With" row `_fields(who)` (~92) reads `event-of(tags).who`.
- **Readers.** `meeting-with-of(tags)` and `occurred-of(tags)` stay, exported from events, as readers over `event-of(tags).who` and `event-start-of(tags)`, so call sites that read them keep working. `MEETING-WITH-KEY` and `OCCURRED-STAGE` are not carried over.
- **Titles and names.** Keep the derived titles ("Meeting with <refs> on <stamp>", ~216-226) and the `meeting-with-<names>` auto-name (~247-253). The stamp formatter is timeline's `_fmt-day`; events does not import timeline, so copy the few lines it needs.
- **What does not come along.** `scheduled:`, `deadline:`, `timeline:` and the `today:`-driven timeline rail (`tl.timeline-view`, ~236). A meeting that needs a log is composed by its caller, `dated(meeting)`; say so in the readme.

## Method and context

- **Blocked on** the bird "Events package and kind" (`events/0.1.0` exists, with `timed`, `event-of`, `event-start-of`, `EVENT-KIND`). Not on the JSCalendar export.
- **Retiring `@rookery/meetings`.** Its directories stay as history (0.2.0 is released; 0.2.1 is not, and gets no further work). Remove it from `CLAUDE.md`'s family list, dependency block, and pure-Typst lists (the "seven dist-less packages" sentence loses one), and add one sentence there that meetings live in `@rookery/events`. `scripts/versions.py` walks every `*/*/typst.toml`, so `just check-versions` still sees the old dirs; that is fine.
- **Callers to move.** `example/content/_lib/rookery.typ:10` (`#import "@rookery/meetings:0.2.1": meetings` becomes events), `example/content/meetings.typ` (2 calls; check its feed `tags/meeting.xml` still finds both), and `site/content/packages/meetings.typ` (the package docs page: fold its content into the events page, or replace it with a pointer; its import pins `meetings:0.2.0`).
- **Tests.** Port `meetings/0.2.1/test/units.typ` (20 asserts; 15 lines mention `occurred`/`meeting-with`, which now assert `event.start` and `event.who`) and `test/view.typ` into `events/0.1.0/test/`, plus: `on:` with a time and `duration:` gives `event.duration`; a meeting's row has `kinds == (EVENT-KIND.id,)` and the `meeting` tag; `occurred-of` returns the start.
- **Waterline** imports `@rookery/meetings:0.2.0`'s `MEETING-KEY, MEETING-WITH-KEY, OCCURRED-STAGE, meeting-with-of, meetings` (`rookery/_lib/rookery.typ:8`, `template.typ:15`) and has 78 `#meeting(` calls. Its migration is the bird "Waterline migrates its cfps and todos to the kind contract".
- **Done when.** `cd events/0.1.0 && just test` passes with the ported tests; `cd example && just build` passes with both meetings in `tags/meeting.xml`; `just check-versions` passes; `rg -n '@rookery/meetings' example site/content -g '!**/build/**'` prints nothing.
The operator confirmed this bird for an agent and asked that open choices follow the decisions already recorded this session (floating times; meetings fold into events with `on:` as start and `with:` as `who`; cfps does not import events; undated weeks are dropped).
