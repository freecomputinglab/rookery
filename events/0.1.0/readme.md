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
  normalized like `#meeting`'s `with:`. **`status`**: `"confirmed"` (default),
  `"tentative"` or `"cancelled"`.

## API

- `event-tags(start:, duration:, ..)` returns the fragment, `(:)` when given nothing.
- `timed(mint)` decorates a minting function: `timed(idea)("x", start: .., ..)`.
- `#event(name, start, duration:, ..)[body]` is `timed(idea)` plus a
  when/where/who block above the body (HTML only).
- Readers over a tag dictionary: `event-of`, `event-start-of`, `event-end-of`,
  `event-duration-of`, `event-all-day`.
- `EVENT-KIND`, from `schema.json`; `$defs/event` constrains the `event` tag.

On the wire a datetime is floating (`2027-03-04T16:00:00`) and a duration is ISO
8601 (`PT1H`, `P3D`, `P1W`).

The package imports `@rookery/core` and nothing else, and never writes a
timeline log.
