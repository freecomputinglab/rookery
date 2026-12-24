---
id: rookery-event-jscalendar-titles-name-a-meeting-55c97584
short-id: 55c
title: Event JSCalendar titles name a meeting's people
created-at: 2026-12-24T12:45:22+01:00
priority: 1
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T12:45:55+01:00
---
`event-to-jscalendar` in `events/0.1.0/src/standard.typ` takes `title` from `core.idea-to-json(row).title`, which flattens a derived title's `ref`s to nothing: `#meeting("x", with: <ag-ada>, on: ..)` exports "Meeting with on 2.3.27", and `#agenda` shows the same. Core's feed beacon (`core/0.2.1/.marrow.typ`) already resolves refs live with `_rec-label(rec, _ref-text-live, fallback: slug)`; `ideas()` labels do too.

Touches: events/0.1.0/src/standard.typ, events/0.1.0/test/units.typ, events/0.1.0/test/agenda-check.sh; core/0.2.1/src/serial.typ only if `idea-to-json` itself should resolve refs

1. Reproduce with a unit test: a meeting with `with:` and no explicit title exports a title containing the participant's title.
2. Fix at the cause: prefer making the exported title come from the same live-resolved label `ideas()` rows carry (`row.label` or equivalent); if `idea-to-json`'s title is wrong for every caller, fix it in core and say so.
3. Tighten `test/agenda-check.sh` to match the participant's name on the meeting row.

VERIFY: `cd events/0.1.0 && just test` and core `just test` pass; `bd status <id>`.