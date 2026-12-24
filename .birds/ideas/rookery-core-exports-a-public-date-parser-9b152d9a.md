---
id: rookery-core-exports-a-public-date-parser-9b152d9a
short-id: 9b1
title: Core exports a public date parser
created-at: 2026-12-24T12:42:01+01:00
priority: 0
labels:
- austringer
deps:
- blocked-by:rookery-json-api-manifest-changes-whenever-any-a6b26b74
closed: true
closed-at: 2026-12-24T12:43:37+01:00
---
`courses/0.1.0/src/course.typ` and `src/standard.typ` import core's private `_date-from-json` and `_day` (`core/0.2.1/src/serial.typ` ~117 and ~138). A package reaching into underscore names breaks silently when core reshapes them.

Touches: core/0.2.1/src/serial.typ, core/0.2.1/src/lib.typ, core/0.2.1/readme.md, core/0.2.1/test/units.typ, courses/0.1.0/src/course.typ, courses/0.1.0/src/standard.typ

1. In core, add public `date-from-json(s)` (same behaviour as `_date-from-json`) and `day-of(d)` (as `_day`), defined in serial.typ beside the private ones, which become aliases or are removed if nothing else uses them (`rg -n '_date-from-json|_day\b' --type-add 'typ:*.typ' -ttyp .`).
2. Export both from core's `lib.typ`; one readme line each.
3. Switch courses' two imports to the public names.

VERIFY: core and courses `just test` pass; `rg -n '_date-from-json' courses/` prints nothing; `bd status <id>`.