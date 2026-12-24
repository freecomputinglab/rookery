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
