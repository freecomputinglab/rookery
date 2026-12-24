---
id: rookery-core-idea-to-json-titles-resolve-refs-bfe54031
short-id: bfe
title: Core idea-to-json titles resolve refs
created-at: 2026-12-24T12:46:06+01:00
priority: 1
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T14:36:04+01:00
---
`idea-to-json` in `core/0.2.1/src/serial.typ` builds `title` from the stored label, which flattens `ref`s in a derived title to nothing ("Meeting with on 2.3.27"). `ideas()` rows (`row.label`) and the feed beacon (`core/0.2.1/.marrow.typ`, `_rec-label(rec, _ref-text-live, fallback: slug)`) resolve them live. Events works around it with `_titled` in `events/0.1.0/src/standard.typ`; todos' `todo-to-jscalendar` and cfps' `cfp-to-jscalendar` still go through `idea-to-json` and the JSON API export may too.

Touches: core/0.2.1/src/serial.typ, core/0.2.1/test/units.typ, events/0.1.0/src/standard.typ (drop `_titled` if redundant)

1. Make `idea-to-json`'s `title` the live-resolved label when called in context (same resolver as the beacon), falling back to today's value.
2. Unit test: an idea titled with a `ref` serializes with the target's title.
3. Run core, todos, cfps, courses and events `just test`.

VERIFY: all five `just test` pass; `bd status <id>`.