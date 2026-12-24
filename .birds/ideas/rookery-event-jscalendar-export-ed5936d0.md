---
id: rookery-event-jscalendar-export-ed5936d0
short-id: ed
title: Event JSCalendar export
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-events
- human
deps:
- blocked-by:rookery-events-package-and-kind-7b2b02cb
closed: true
closed-at: 2026-12-24T12:33:49+01:00
---
The `event` tag is shaped for writing Typst, not for calendar software, so the event kind has no `standard` converter. Until it has one, an event cannot reach a JSON consumer in a standard form, and cannot join the `.ics` path that todos, cfps and meetings are getting.

## Solution

`event-to-jscalendar(row)` maps a note's `event` tag to a JSCalendar `Event` (RFC 8984) and becomes `EVENT-KIND`'s `standard`. It is a mapping and stores nothing. Tags stay the primitive, and the JSCalendar object exists only as output.

| `event` tag | JSCalendar |
| --- | --- |
| note name | `uid` |
| note title (plain text) | `title` |
| note `created` | `updated` (mandatory in RFC 8984); panic naming the note when there is no `created` |
| `start` | `start` as `LocalDateTime` (`YYYY-MM-DDTHH:MM:SS`, no zone) |
| date-only `start` | `showWithoutTime: true` |
| `duration` | `duration`, ISO 8601, omitted when zero |
| `zone` | `timeZone`; `"AoE"` becomes `Etc/GMT+12` |
| `repeat` | one `recurrenceRules` entry: `frequency` (from `every`), `interval`, `byDay` (from `on`), `until` or `count` |
| `except` | `recurrenceOverrides` keyed by each date's `LocalDateTime`, each `{"excluded": true}` |
| `where` | `locations`, keys `"1"`, `"2"`, ..., each `{"@type": "Location", "name": ..}` |
| `who` | `participants`, keyed by note name, `{"@type": "Participant", "name": <title>, "roles": {"attendee": true}}` |
| `status` | `status`, omitted when `confirmed` |

The package also exports the pure builders this converter is made of: `jscal-event(..)`, `jscal-task(..)` and `jscal-group(..)`. Each takes Typst values and returns a conformant dictionary. They exist so that other kinds' converters (the course kind's Group, in the bird "Courses on events") assemble JSCalendar objects the same way instead of hand-rolling them. Rookery-only facts go under a vendor property `fcl.ohrg.org:<package>`, one per package per object, which is how RFC 8984 §3.3 names an extension.

iCalendar text is not rookery's job: a project publishes events with `feed(format: "ics", sources: (idea-source(kind: EVENT-KIND, calendar: true),))`, and `@rheo/feeds` 0.1.2 lowers the objects. Recurrence, `excluded` overrides, `timeZone`, `relatedTo` and `Group` are lowered by the rheo bird "Feeds lowers JSCalendar recurrence, groups and zones" (`/home/lox/code/_tangled/fcl.ohrg.org/rheo`, `rh-feeds-lowers-jscalendar-recurrence-ada0c4c6`), so emit only the JSCalendar subset that bird's table lists.

## Method

- **Where.** `events/0.1.0/src/standard.typ` for the converter and builders, `src/kind.typ` to pass `standard: event-to-jscalendar`, No change to core.
- **Date formatting.** Use core's `jscal-local`/`jscal-utc` (`core/0.2.1/src/jscal.typ`, added by the bird "Core idea events on the wire"); `events` imports only core.
- **Source of truth.** RFC 8984: §5.1 (Event: `start` mandatory, `duration` default `PT0S`, `status` confirmed/cancelled/tentative), §4.3 (recurrence; several `recurrenceRules` are unioned; an `excluded` override removes an occurrence), the Participant object (`roles` is a map of role to `true`, and is mandatory), §5.3 (a Group may carry only `@type`, `uid`, `prodId`, `created`, `updated`, `title`, `description`, `descriptionContentType`, `links`, `locale`, `keywords`, `categories`, `color`, `timeZones`, plus `entries`). The RFC ships no JSON Schema of its own.
- **Not in scope.** Expanding recurrence into occurrences. That is the bird "Event recurrence and agenda".
- **Done when.** `cd events/0.1.0 && just test` passes, with units for: a pinpoint, an all-day span, a weekly `repeat` with `except`, `"AoE"`, and the missing-`created` panic. `events(kind: EVENT-KIND, format: "standard")` returns one object per event note, and every object in the test fixture validates against the event schema check added for `feat-idea-kinds` (`just validate-schemas`).

The operator confirmed this bird for an agent and asked that open choices follow the decisions already recorded this session (floating times; meetings fold into events with `on:` as start and `with:` as `who`; cfps does not import events; undated weeks are dropped).
