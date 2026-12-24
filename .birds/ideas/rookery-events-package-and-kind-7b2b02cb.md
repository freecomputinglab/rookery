---
id: rookery-events-package-and-kind-7b2b02cb
short-id: 7b
title: Events package and kind
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-events
- human
deps:
- blocked-by:rookery-timeline-schema-and-dated-kind-b305ecd1
closed: true
closed-at: 2026-12-24T12:30:18+01:00
---
A rookery has three kinds of note that say when something takes place, and each says it differently. A `#meeting` writes one `occurred` entry into its timeline log. A `#cfp` has a deadline and nothing about the event it calls for. A `#course` carries weekday-and-clock-time meeting slots anchored to no date. Nothing lets a hand-written note say "this happens on 4 March, 16:00 to 17:00, in Room 201", so nothing can answer "what is on next Tuesday". This bird adds `@rookery/events`: the package, its one tag, and its kind.

## Solution

**Design rule for every bird labelled `feat-events`.** Tags are the stored primitive. JSCalendar (RFC 8984) is never stored. It is the event kind's `standard`, produced on export by a converter (the bird "Event JSCalendar export"). So the `event` tag is shaped for a person writing Typst, not for the RFC, and nothing duplicates it in `data`.

**The `event` tag.** One valued key, in one of two forms, like a timeline entry:

```typ
// an instant (zero duration)
tags: (event: datetime(year: 2027, month: 3, day: 4, hour: 16, minute: 0, second: 0))

// a one-hour talk
tags: (event: (start: datetime(.., hour: 16, ..), duration: duration(hours: 1), where: "Room 201"))

// three days: a date with no time is all-day
tags: (event: (start: datetime(year: 2027, month: 6, day: 10), duration: duration(days: 3), where: "Lisbon"))

// a weekly slot
tags: (event: (
  start: datetime(.., hour: 9, minute: 30, ..), duration: duration(minutes: 75),
  repeat: (every: "week", on: ("mo", "we"), until: datetime(year: 2026, month: 12, day: 10)),
  except: (datetime(year: 2026, month: 11, day: 25),),
))
```

Dictionary keys: `start` (required), `duration`, `zone`, `repeat`, `except`, `where`, `who`, `status`. Nothing else is stored, and everything else is derived:

- **End**: start plus duration. There is no end key.
- **All-day**: true when `start` has no time. `datetime(year:, month:, day:)` carries no hour, so the date shape itself says it.
- **Duration default**: zero for a datetime, one day for a date.
- **`repeat`**: a string (`"daily"`, `"weekly"`, `"monthly"`, `"yearly"`), or a dictionary with `every` (`"day"`, `"week"`, `"month"`, `"year"`), optional `interval`, `on` (weekday codes `mo`..`su`), and at most one of `until` and `count`. That vocabulary is the whole recurrence subset the package expands, so the constructor can reject anything outside it.
- **`zone`**: an IANA name, or `"AoE"` for Anywhere-on-Earth (exported as `Etc/GMT+12`). Absent means floating time. Typst has no time zones, so every comparison against `today:` is wall-clock in the event's own zone.
- **`where`**: a string or array of strings. **`who`**: note references normalized the way `#meeting`'s `with:` normalizes them. **`status`**: `"confirmed"` (default), `"tentative"` or `"cancelled"`.

**API.** `event-tags(..)` returns the fragment (and `(:)` when given nothing). `timed(mint)` is a decorator shaped like timeline's `dated(mint)`, which merges the fragment into `tags:` and passes `EVENT-KIND`. `#event(name, start, duration:, ..)[body]` is `timed(idea)` plus a when/where/who block above the body. Readers take the tag dictionary: `event-of(tags)` (always the dictionary form), `event-start-of`, `event-end-of`, `event-all-day(tags)`.

**The kind.** `events/0.1.0/schema.json` with `$defs/event` constraining the `event` tag (either form), `x-rookery.kinds.event` with tag `event` and standard JSCalendar Event, and `EVENT-KIND` in `src/kind.typ`, under the kind contract of the birds labelled `feat-idea-kinds`. The `standard` converter is added by "Event JSCalendar export".

## Method

- **Where.** New `events/0.1.0/`: `typst.toml` (version 0.1.0, `[tool.rookery.requires]` with `core`), `Justfile` modelled on `timeline/0.2.1/Justfile` (`test:` compiles `test/units.typ` and `test/view.typ`, then runs `test/check.sh`), `src/`, `test/`, `readme.md`. `scripts/versions.py` discovers packages with `ROOT.glob("*/*/typst.toml")`, so `just check-versions` picks it up with no registration. The import graph is `events -> core`. `events` does not import `timeline`, because it never writes `timeline-log`: when a thing happens is not what happened to it, and a weekly slot would otherwise put 28 entries on the rail.
- **CLAUDE.md.** Add `events` to the family list in the intro, to the dependency block (`events    -> core`), and to the pure-Typst lists (the "Pure-Typst packages" section and the "six dist-less pure-Typst packages" sentence, which becomes seven).
- **Durations on the wire.** `_json-value` in `core/0.2.1/src/serial.typ` turns a `duration` into `repr(v)`, which is Typst syntax rather than ISO 8601. Change it to ISO 8601 (`PT1H15M`, `P3D`, `P1W`), so the event kind's schema can describe the serialized tag. `core/0.2.1` has no release tag, so edit it in place. Datetimes with a time already serialize with a trailing `Z` (`_date-to-json`), although event times are wall-clock. Leave that as it is: `zone` travels beside `start`, and the JSCalendar export uses its own `LocalDateTime` formatting.
- **Decided.** `#event` takes `start` positionally: `#event("talk", datetime(..), duration: ..)`.
- **Not in scope.** The JSCalendar converter, recurrence expansion and the agenda. Those are the birds "Event JSCalendar export" and "Event recurrence and agenda".
- **Done when.** `cd events/0.1.0 && just test` passes, with unit tests for: both tag forms, derived end, all-day from a date-only start, the duration defaults, `repeat` shorthand and dictionary, a rejected `repeat` (`every: "fortnight"`), and `"AoE"` accepted. `just check-versions` passes at the root.

## Decision

The operator confirmed this bird for an agent. Times are floating (no `Z`).
