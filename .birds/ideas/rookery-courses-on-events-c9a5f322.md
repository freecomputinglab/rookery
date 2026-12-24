---
id: rookery-courses-on-events-c9a5f322
short-id: c9a
title: Courses on events
created-at: 2026-12-24T09:52:22+01:00
priority: 1
labels:
- feat-events
- human
deps:
- blocked-by:rookery-events-package-and-kind-7b2b02cb
- blocked-by:rookery-event-jscalendar-export-ed5936d0
- blocked-by:rookery-courses-unpack-record-into-tags-09100a4a
- blocked-by:rookery-courses-adopt-the-kind-contract-d8c86740
closed: true
closed-at: 2026-12-24T12:41:34+01:00
---
A course is an event with a schedule, but `@rookery/courses` keeps its meeting slots, weeks and assignments as registrar-shaped data that no calendar can read, and the course kind has no open-standard form. This bird gives the course kind a JSCalendar converter, without storing anything new.

## Solution

`course-to-jscalendar(row)` becomes `COURSE-KIND`'s `standard`. It reads the course's scalar facts from its `course-*` tags (school, term, code, section, instructors, url, withdrawn, start and end) and its nested material (`meetings`, `weeks`, `assignments`) from `data`, and returns a JSCalendar `Group` built with `@rookery/events`' builders (`jscal-group`, `jscal-event`, `jscal-task`). The record, the importer's output, `#course` and its rendering are all unchanged. A course is NOT minted through `timed(..)` and carries no `event` tag, because that would store the meeting pattern twice, once in `data.meetings` and once in the tag.

| course | JSCalendar |
| --- | --- |
| note name | Group `uid`; an entry's `uid` is `<name>/<entry key>` |
| `name`, `description` | Group `title`, `description` |
| `url` | Group `links`, `rel: "describedby"` |
| `updatedAt`, else note `created` | Group `updated` |
| school, term | Group `keywords`, the same strings as the `school-` and `term-` flat tags |
| `meetings[]` | one Event per distinct (start, end, location): weekly rule with `byDay` on the weekdays sharing it, `start` the first meeting on or after the anchor (below), `until` the end anchor, `locations` |
| `instructors` | `participants` on each meeting Event, role `chair` |
| `withdrawnAt` | `status: "cancelled"` on each meeting Event |
| `weeks[]` | one Event per dated week: `start` its date, `duration: "P1W"`, `showWithoutTime: true`, `title` from number and topic, `description` from notes, `relatedTo` the next week with `next` |
| `assignments[]` | one Task each with `due`, `showWithoutTime: true`, `relatedTo` its week's Event with `parent` when `week` is set |

Facts with no JSCalendar property go under `fcl.ohrg.org:courses`: on the Group, `school`, `termCode`, `termLabel`, `registrarKey`, `courseCode`, `section` and `registrarExtra`; on a week's Event, `week` (its number) and `readings` (the reading objects verbatim: `id` a citation key, `text`, `locator`, `label`, `required`, `note`); on an assignment's Task, `weight`. A Group may not carry `participants`, `status` or `locations` (RFC 8984 §5.3), which is why those sit on the meeting Events.

## Method

- **Anchoring the meetings.** An Event needs a `start`, and `meetings[]` is only a weekday and two clock times. Anchor on the `course-start`/`course-end` tags (the first and last day of the section, added by the bird "Importer records section start and end dates"). Without them, fall back to the first and last dated week. With neither, put `meetings` verbatim under the Group's `fcl.ohrg.org:courses` and emit no meeting Events, so the course still exports and the agenda simply has nothing to expand.
- **Where.** `courses/0.1.0/src/standard.typ`, `src/kind.typ` (pass `standard:`), `typst.toml` (`[tool.rookery.requires]` gains `events = ">=0.1.0, <0.2.0"`), CLAUDE.md's graph line (`courses   -> core, events`). `courses/0.1.0` has no release tag, so edit it in place.
- **Source of truth.** The record shape is `$defs/record` in `courses/0.1.0/schema.json` after the bird "Courses adopt the kind contract". The fixture `courses/0.1.0/test/fixtures/sample.json` has weekly meeting slots and dated weeks.
- **Decided.** An undated week (no `date`) is dropped from the export; it cannot be an Event without `start`.
- **Done when.** `cd courses/0.1.0 && just test` passes, with units asserting the Group's entry count and types for `sample.json`, a two-slot course giving two meeting Events, a withdrawn course's cancelled status, and the unanchored fallback. The converter's output for the fixture validates against `just validate-schemas`.

The operator confirmed this bird for an agent (by extension of their instruction to take open decisions from answers already given this session and keep flying).
