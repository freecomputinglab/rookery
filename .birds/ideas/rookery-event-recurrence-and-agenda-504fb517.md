---
id: rookery-event-recurrence-and-agenda-504fb517
short-id: '50'
title: Event recurrence and agenda
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-events
- human
deps:
- blocked-by:rookery-event-jscalendar-export-ed5936d0
- blocked-by:rookery-core-idea-events-on-the-wire-7522a279
- blocked-by:rookery-meeting-feed-titles-name-the-48426176
closed: true
closed-at: 2026-12-24T12:44:55+01:00
---
An event can say that it repeats weekly until December, but nothing turns that into dated occurrences. So no view can list what happens on a given day, and the deadlines of todos and cfps never appear beside the events happening around them.

## Solution

- **`occurrences(obj, from:, to:)`** takes a JSCalendar object, not a note: an `Event`, a `Task`, or a `Group` whose entries are either. It returns dated instances between `from` and `to`, each carrying the `uid` of the object it came from, plus its title, start, end and locations. A Task yields one instance, at its `due`. Taking objects rather than tags is what lets one function serve every kind, because each kind's `standard` converter already produces them.
- **The subset expanded** is the one the `event` tag's `repeat` vocabulary allows: `frequency` daily, weekly, monthly or yearly; `interval`; plain `byDay` (no `nth`); `byHour` and `byMinute`; `until` or `count`; several rules unioned; and `recurrenceOverrides` that exclude an occurrence, add one, or patch `start`, `duration`, `title` or `locations`. An object from another kind's converter that uses anything else makes `occurrences` panic, naming the property. The object itself stays valid and still exports; only the agenda cannot draw it. Widening the subset later is a patch release, and the readme says so.
- **`#agenda(kinds:, from:, to:, today:)`** shows one row per occurrence or due date across the corpus. For each kind in `kinds:` whose `standard` is JSCalendar, it calls core's `events(kind: K, format: "standard")` and feeds the results to `occurrences`. That is how events, todos, cfps, meetings and courses all appear: through their converters, with no reading of `timeline-log` here and nothing registered by beacon. `today:` is explicit, as in `cfps`, and marks past rows.

## Method

- **Where.** `events/0.1.0/src/occur.typ` and `src/agenda.typ`, exported from `src/lib.typ`.
- **Name clash.** Core's wire bird adds a function called `events(..)`, and this package is `@rookery/events`. They don't collide in Typst, but a file importing `events` from core next to this package's names should alias one of them. Say so in the readme.
- **Context.** Comparisons are wall-clock in each object's own `timeZone`, because Typst has no zones. Month arithmetic (monthly on the 31st) follows RFC 5545: a month with no such day has no occurrence.
- **Decided.** `#agenda` groups rows by day: a heading per date, that day's occurrences under it.
- **Done when.** `cd events/0.1.0 && just test` passes, with units for: a weekly rule with two `byDay`s over four weeks, `count`, `until`, an excluded override, a Group whose entries are one Event and one Task, and the panic for `bySetPosition`. A view test draws an agenda over a fixture with an event, a todo with a deadline, and a meeting.

The operator confirmed this bird for an agent (by extension of their instruction to take open decisions from answers already given this session and keep flying).
