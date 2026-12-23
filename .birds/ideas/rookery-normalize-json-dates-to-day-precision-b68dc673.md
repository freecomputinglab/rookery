---
id: rookery-normalize-json-dates-to-day-precision-b68dc673
short-id: b68
title: Normalize JSON dates to day precision
created-at: 2026-12-23T17:53:26+01:00
priority: 3
labels:
- feat-courses
- austringer
deps: []
closed: true
closed-at: 2026-12-23T17:54:19+01:00
---
## Goal

A course file whose `created` or `data.updatedAt` is a full RFC 3339 timestamp (as the importer writes, e.g. `2026-12-23T10:00:00Z`) builds in a site that also has date-only notes in the same feed. Today `rheo compile` of such a site fails with "cannot compare datetime and date": core's `_date-from-json` returns a date-only `datetime` for `YYYY-MM-DD` and a date+time `datetime` for a timestamp, and `@rheo/feeds` sorts both together. Core's `created` is a day everywhere else (`#idea(created: datetime(year:, month:, day:))`), so day precision is the shape to keep.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Read `CLAUDE.md` "Comment style".

Facts:
- `_date-from-json` in `core/0.2.1/src/serial.typ` (`rg -n '#let _date-from-json' core/0.2.1/src/serial.typ`) parses both forms; keep it as is (it is a general parser and is tested).
- `idea-from-json` in the same file passes the parsed `created` to `idea`.
- `course-updated(row)` in `courses/0.1.0/src/course.typ` (`rg -n 'course-updated' courses/0.1.0/src/course.typ`) returns `_date-from-json(data.updatedAt)` else `row.created`.

## Steps

1. In `idea-from-json`, truncate the parsed `created` to a day: `datetime(year: d.year(), month: d.month(), day: d.day())` when it is not none. Add a short private helper (e.g. `_day(d)`) in `serial.typ` and use it.
2. In `course-updated`, apply the same truncation to the parsed `updatedAt` (import the helper by name from core; underscore names are importable by name, as cfps does with `_merge-base-tags`).
3. Tests: in `core/0.2.1/test/units.typ`, assert `idea-from-json` with `created: "2026-03-04T10:00:00Z"` yields a row whose `created == datetime(year: 2026, month: 3, day: 4)` (add the helper to the underscore import list if you test it directly). In `courses/0.1.0/test/units.typ`, assert `course-updated` on a row with a timestamp `updatedAt` equals the day-only datetime.
4. One sentence in `courses/0.1.0/readme.md` where `course-updated` is described: dates are kept to the day.

## Touches

Touches: core/0.2.1/src/serial.typ, core/0.2.1/test/units.typ, courses/0.1.0/src/course.typ, courses/0.1.0/test/units.typ, courses/0.1.0/readme.md

## Done when

`cd core/0.2.1 && just test` and `cd courses/0.1.0 && just test` pass; then, temporarily changing `created` in `example/content/courses/econ-2-001.json` to `"2026-12-23T10:00:00Z"`, `cd example && just build` exits 0 (revert the JSON after).