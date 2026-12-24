# @rookery/events

Notes that say when and where something takes place. One tag, `event`, its kind,
and an `#event` constructor.

```typst
#import "@rookery/events:0.1.0": event

#event("talk", datetime(year: 2027, month: 3, day: 4, hour: 16, minute: 0, second: 0),
  duration: duration(hours: 1), where: "Room 201")[Notes on the talk.]
```

The tag is the stored primitive. JSCalendar (RFC 8984) is the kind's `standard`,
produced on export, never stored.

## The tag

One valued key, `event`, in one of two forms.

```typst
// an instant
tags: (event: datetime(year: 2027, month: 3, day: 4, hour: 16, minute: 0, second: 0))

// a dictionary
tags: (event: (start: .., duration: duration(hours: 1), where: "Room 201"))
```

Dictionary keys: `start` (required), `duration`, `zone`, `repeat`, `except`,
`where`, `who`, `status`. Everything else is derived:

- **End**: start plus duration. For an all-day event it is the day after the last.
- **All-day**: `start` has no time (`datetime(year:, month:, day:)`).
- **Duration default**: zero for a datetime, one day for a date. An all-day
  duration is whole days.
- **`repeat`**: `"daily"`, `"weekly"`, `"monthly"`, `"yearly"`, or a dictionary
  with `every` (`"day"`, `"week"`, `"month"`, `"year"`), optional `interval`,
  `on` (`"mo"`..`"su"`), and at most one of `until` and `count`. Anything else
  panics.
- **`zone`**: an IANA name, or `"AoE"`. Absent means floating. Times are
  wall-clock in the event's own zone.
- **`where`**: a string or an array of strings. **`who`**: note references,
  normalized to bare names (a label, `"x"` or `"idea:x"` all store `"x"`). **`status`**: `"confirmed"` (default),
  `"tentative"` or `"cancelled"`.

## API

- `event-tags(start:, duration:, ..)` returns the fragment, `(:)` when given nothing.
- `timed(mint)` decorates a minting function: `timed(idea)("x", start: .., ..)`.
- `#event(name, start, duration:, ..)[body]` is `timed(idea)` plus a
  when/where/who block above the body (HTML only).
- Readers over a tag dictionary: `event-of`, `event-start-of`, `event-end-of`,
  `event-duration-of`, `event-all-day`.
- `EVENT-KIND`, from `schema.json`; `$defs/event` constrains the `event` tag.
- `meetings(..page-tags)` returns a `#meeting` constructor; `meeting` is the
  bare one. See below.

## Meetings

A meeting is an event with people attached: the `event` tag plus the presence
tag `meeting` (`MEETING-KEY`), so `tags:meeting` finds every one.

```typst
#import "@rookery/events:0.1.0": meetings

#let meeting = meetings("lab")

#meeting(<dv-27-3-4>, with: <doshi-velez-finale>,
  on: datetime(year: 2027, month: 3, day: 4, hour: 16, minute: 0, second: 0),
  duration: duration(hours: 1), where: "Room 201")[What was said.]
```

- **`on:`** is the event's `start`: a date for an all-day meeting, a datetime
  for a timed one. It also sets the note's `created`, so give one of the two.
- **`with:`** is the event's `who`: a label, a string, or an array of them.
- **`duration:`**, **`zone:`**, **`where:`**, **`repeat:`**, **`except:`** and
  **`status:`** pass through to the event. Every one of them, `with:`
  included, needs `on:`.
- **Title.** An untitled meeting is called "Meeting with <refs> on 10.9.26",
  or "Meeting on 10.9.26" with no `with:`; the refs resolve to each person's
  own title.
- **Record.** A dated meeting opens with a "Meeting" block (When, Where, With),
  the same markup and classes as `#event`'s. A dateless meeting has none.
- **Readers.** `meeting-with-of(tags)` is the event's `who`, `()` when absent;
  `occurred-of(tags)` is its start.
- **Kind.** A dated meeting is kind `event`, exported as a JSCalendar `Event`.
  A dateless one carries only the `meeting` tag.
- `meetings(..)` takes the page's tags positionally, any shape a `tags:` takes.
  `today:` is accepted on the factory and per call, and unused.

A meeting writes no timeline log, and refuses `scheduled:`, `deadline:` and
`timeline:`. A meeting that needs one is composed by the caller:
`dated(meeting)` with `@rookery/timeline`'s `dated`.

On the wire a datetime is floating (`2027-03-04T16:00:00`) and a duration is ISO
8601 (`PT1H`, `P3D`, `P1W`).

The package imports `@rookery/core` and nothing else, and never writes a
timeline log.

## JSCalendar

The `event` kind's `standard` converter, `event-to-jscalendar`, maps a note to a
JSCalendar `Event`. Core's `events` applies it to every note of the kind:

```typst
#import "@rookery/core:0.2.1": events
#import "@rookery/events:0.1.0": EVENT-KIND

#context events(kind: EVENT-KIND, format: "standard")
```

- One `Event` per note, with `uid` the note's name.
- Times are floating `LocalDateTime`s. `timeZone` comes from `zone`, with `AoE`
  written as `Etc/GMT+12`; absent `zone` leaves it out.
- A rule's `until` becomes a `count` when the zone is not UTC-like or an
  `Etc/GMT±N` zone: iCalendar wants a zoned `UNTIL` in UTC, which needs a zone
  database. `count` is the number of occurrences from `start` up to `until`,
  excluded dates included. Unzoned events and those fixed zones keep `until`.
- An all-day event sets `showWithoutTime`.
- `updated` is the note's `created`, which JSCalendar requires. A note without
  `created` panics.
- `where` becomes `locations`. `who` becomes `participants`, each named by the
  referenced note's title, or its name when it has none.
- `except` becomes `recurrenceOverrides`, each marked `excluded`. A bare date in
  `except` takes the start's time.

The builders behind it are exported from the package and return conformant
dictionaries. They take Typst values, not notes, and put nothing under
`fcl.ohrg.org:<package>` unless a caller passes it through `extra:`.

- `jscal-rule(repeat)` returns one `RecurrenceRule` from a shorthand string or a
  dictionary of `every`, `interval`, `on`, `until` and `count`.
- `jscal-event(uid, title, start, updated: none, duration: none, zone: none,
  rules: (), excluded: (), locations: (), participants: (), status: none,
  extra: (:))` returns an `Event`. Omitted arguments leave their property out.
- `jscal-task(uid, title, start: none, due: none, updated: none, zone: none,
  progress: none, extra: (:))` returns a `Task`, shown without a time only when
  every date it has is a bare date.
- `jscal-group(uid, title, entries, updated: none, description: none,
  keywords: none, extra: (:))` returns a `Group` of event and task objects.

## Occurrences and the agenda

`occurrences(obj, from:, to:)` turns one JSCalendar object into dated
instances. It takes objects, not notes, so any kind whose `standard` converter
yields an `Event`, a `Task` or a `Group` of them is expanded by the same code.

```typst
#import "@rookery/events:0.1.0": occurrences, event-to-jscalendar

#occurrences(obj, from: datetime(year: 2027, month: 3, day: 1),
  to: datetime(year: 2027, month: 3, day: 31))
```

- Each instance is `(uid, type, title, start, end, all-day, zone, locations)`:
  `uid` is the object's, `type` is `"Event"` or `"Task"`, `locations` an array
  of names. `start` and `end` are full datetimes, midnight for an all-day
  instance, so instances of any kind compare and sort. They come back sorted.
- `from` and `to` are inclusive. A bare date `from` is that day's start, a bare
  date `to` its end. An instance is in the window when its start is.
- A `Task` yields one instance at its `due`, with `end` equal to `start`, and
  none without a `due`. A `Group` yields its entries' instances.
- Times are wall-clock in the object's own `timeZone`. Typst has no zones, so
  nothing is converted and `zone` only travels beside the instance.

The recurrence subset expanded is the one `repeat` can say, read as the
JSCalendar export writes it:

- `frequency` daily, weekly, monthly or yearly; `interval`; `byDay` without
  `nthOfPeriod`; `byHour` and `byMinute` (not on an all-day object); `until` or
  `count`. Several rules are unioned.
- The object's `start` is always the first occurrence and counts toward
  `count`, whether or not it matches the rule. A bare-date `until` is exported
  as 23:59:59 of that day, so that day's occurrence is kept.
- Weeks start on Monday. A weekly rule with `byDay` yields those days of each
  week; a monthly or yearly one with `byDay` yields every such weekday of the
  month or year.
- Monthly on the 31st, or yearly on 29 February, follows RFC 5545: a month or
  year with no such day has no occurrence.
- `recurrenceOverrides` keyed at an occurrence's start exclude it
  (`excluded: true`) or patch its `start`, `duration`, `title` or `locations`.
  An override at no generated start adds an occurrence. An `except` date is
  exported as such an override at the start's time, so it removes exactly the
  occurrence it names.

Anything else panics, naming the property: `bySetPosition`, `byMonth`,
`nthOfPeriod`, `excludedRecurrenceRules`, a patch path like `locations/1/name`,
recurrence on a `Task`. The object stays valid and still exports; only the
agenda cannot draw it. Widening the subset is a patch release.

`#agenda(kinds:, from:, to:, today:)` draws every occurrence and due date in
the range, a heading per day and that day's rows under it:

```typst
#import "@rookery/events:0.1.0": agenda, EVENT-KIND
#import "@rookery/todos:0.2.2": TODO-KIND

#agenda(kinds: (EVENT-KIND, TODO-KIND),
  from: datetime(year: 2027, month: 3, day: 1), to: datetime(year: 2027, month: 3, day: 31),
  today: datetime(year: 2027, month: 3, day: 4))
```

- For each kind in `kinds:` (default `(EVENT-KIND,)`) it calls core's
  `events(kind: K, format: "standard")` and expands what comes back, so
  events, meetings, todos, cfps and courses all appear through their own
  converters. A kind whose standard is not JSCalendar panics.
- A note several kinds cover (a cfp is also a todo) appears once, in the form
  of the first kind in `kinds:` that lists it.
- `today:` is required, as Typst has no clock. Rows on days before it carry
  `.agenda-past`. A row sits under the day it starts on.
- A row links to its note when its `uid` names one. `empty:` is shown when the
  range holds nothing. HTML only, like the record block.
- `agenda-rows(kinds:, from:, to:)` returns the rows unrendered, each an
  instance plus `kind`, the kind's tag. It must run inside `context`.

Core also exports a function called `events`. It does not collide with this
package's name, but a file importing core's `events` beside this package's
names reads better with one of them aliased:
`#import "@rookery/core:0.2.1": events as core-events`.
