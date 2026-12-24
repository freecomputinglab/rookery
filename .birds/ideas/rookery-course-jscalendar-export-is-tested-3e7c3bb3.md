---
id: rookery-course-jscalendar-export-is-tested-3e7c3bb3
short-id: '3e7'
title: Course JSCalendar export is tested through a minted note
created-at: 2026-12-24T12:42:01+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T12:42:18+01:00
---
`courses/0.1.0/test/units.typ` tests `course-to-jscalendar` (`src/standard.typ`) on hand-built rows with string tags, so whether real `ideas(values: true)` rows (with `tags-dict`) carry `course-start`/`course-end` as strings or datetimes is untested.

Touches: courses/0.1.0/test/units.typ (or a new test/standard.typ wired into the Justfile), courses/0.1.0/Justfile if a new file

1. Mint `test/fixtures/sample.json` through `#course` (as `test/units.typ` or `test/view.typ` already does), then in `#context` take its row from `ideas(values: true)` (core) and call `course-to-jscalendar` on it.
2. Assert the Group's uid, at least one meeting Event's `start`, and `until`.

VERIFY: `cd courses/0.1.0 && just test` passes; `bd status <id>`.