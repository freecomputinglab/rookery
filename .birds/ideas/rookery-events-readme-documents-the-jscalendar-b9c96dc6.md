---
id: rookery-events-readme-documents-the-jscalendar-b9c96dc6
short-id: b9c
title: Events readme documents the JSCalendar export
created-at: 2026-12-24T12:34:08+01:00
priority: 1
labels:
- austringer
deps:
- blocked-by:rookery-events-absorb-meetings-e5602ba3
closed: true
closed-at: 2026-12-24T12:39:23+01:00
---
`events/0.1.0/readme.md` does not mention `event-to-jscalendar` (`events/0.1.0/src/standard.typ`), the exported builders `jscal-event`, `jscal-task`, `jscal-group`, `jscal-rule`, or that an event note needs `created` for `format: "standard"` (the converter panics without it).

Touches: events/0.1.0/readme.md

1. Add a "JSCalendar" section: `events(kind: EVENT-KIND, format: "standard")` returns one Event per note; `uid` is the note name; times are LocalDateTime with `timeZone` from `zone` (`AoE` → `Etc/GMT+12`); all-day sets `showWithoutTime`; `created` is required.
2. List the four builders with their signatures as in `src/standard.typ`.

VERIFY: `cd events/0.1.0 && just test` passes; `bd status <id>`.