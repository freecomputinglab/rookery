---
id: rookery-decide-event-open-questions-b920b181
short-id: b92
title: Decide event open questions
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-events
- human
deps: []
closed: true
closed-at: 2026-12-24T10:29:55+01:00
---
Three questions block parts of the events and kinds work (birds labelled `feat-events` and `feat-idea-kinds`), and each is a design call rather than implementation.

## Decide

1. **The zone of a timeline deadline.** A call's deadline is often Anywhere-on-Earth (`Etc/GMT+12`) while its event is in Lisbon. A timeline entry can carry a free `zone` key, but `deadline:` writes a bare date. Option A: `cfps` takes `deadline-zone:` and writes the entry in its dictionary form (local to cfps). Option B: timeline grows a zone argument for every family (right if todos want it too).
2. **`#meeting` as an event.** A meeting is a pinpoint with participants, and its `occurred` log entry stands in for an occurrence. Moving `#meeting` onto `timed(idea)` would make it kind `event` and give it the full JSCalendar Event, which would replace the narrower `meeting-to-jscalendar` converter. Decide whether to do it, and whether `occurred` then goes away.

3. **What a time of day means on the wire.** `_date-to-json` in `core/0.2.1/src/serial.typ` writes any datetime that has a time as `YYYY-MM-DDTHH:MM:SSZ`. A Typst datetime has no zone, so the `Z` asserts UTC for what is really wall-clock time, and every JSON consumer (the static API, the TUI) will read a 16:00 meeting as 16:00 UTC. The bird "Timeline schema and dated kind" hardcodes that `Z` in its timestamp pattern. Option A: write floating time (no `Z`), matching JSCalendar's `LocalDateTime`, and fix it in the bird "Core idea events on the wire" before the wire shape is published. Option B: keep `Z` and document that rookery times are UTC, which makes authors convert. Decide before "Core idea events on the wire" flies.

## Method and context

- Record each decision as a bird (or as an edit to the affected one) once made. This bird exists so the questions aren't lost in a design document.
## Decided (2026-12-24)

1. Deadline zones live in timeline, for every family: `dated(..)` takes `zone:` (an IANA name or `AoE`), stamped on the `scheduled`/`deadline` entries. Bird "Timeline stages carry a zone".
2. Meetings are events. `@rookery/events` absorbs `@rookery/meetings`: `on:` becomes `event.start` (no `occurred` entry), `with:` becomes `event.who` (no `meeting-with` tag), the `meeting` presence tag stays, and there is no meeting kind. Bird "Events absorb meetings"; the meeting-kind and meeting-converter birds are deleted.
3. A time of day serializes as floating time, `YYYY-MM-DDTHH:MM:SS`, no `Z`. Applied in "Core idea events on the wire" (with core's `jscal-zone`) and in the timeline schema's timestamp pattern.
