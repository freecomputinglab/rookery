---
id: rookery-decide-whether-jscalendar-builders-move-546f5e82
short-id: '546'
title: Decide whether JSCalendar builders move into core
created-at: 2026-12-24T12:34:08+01:00
priority: 0
labels:
- austringer
- human
deps: []
closed: false
---
`events/0.1.0/src/standard.typ` exports `jscal-event`, `jscal-task`, `jscal-group`, `jscal-rule`. `todos/0.2.2/src/standard.typ` `todo-to-jscalendar` and cfps' `cfp-to-jscalendar` hand-roll the same JSCalendar assembly and cannot import events (no dependency edge). Decide: move the builders into core (next to `core/0.2.1/src/jscal.typ` if present) so all three share them, or keep them per package.