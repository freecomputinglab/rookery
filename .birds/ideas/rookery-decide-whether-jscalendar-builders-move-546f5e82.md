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
closed: true
closed-at: 2026-12-26T15:46:31+01:00
---
`packages/events/0.1.0/src/standard.typ` defines the JSCalendar builders `jscal-rule`, `jscal-event`, `jscal-task` and `jscal-group` (`rg -n '#let jscal-' packages/events/0.1.0/src/standard.typ`). Who uses them today:

- `courses/0.1.0/src/standard.typ` imports all four from `@rookery/events:0.1.0`, so courses already depends on events.
- `todos/0.2.2/src/standard.typ` `todo-to-jscalendar` hand-rolls its Task dictionary instead of calling `jscal-task`; todos has no dependency on events. It does import core's date helpers (`jscal-local`, `jscal-utc`, `jscal-zone`) from `core/0.2.1/src/jscal.typ`.
- `cfps/0.2.2/src/kind.typ` builds on `todo-to-jscalendar(row)` and adds vendor keys, so it inherits todos' hand-rolled Task rather than duplicating it.

Decide: move the four builders into core's `src/jscal.typ`, beside the date helpers, so events, courses and todos share one implementation (todos switching to `jscal-task`), or keep them in events and leave todos' hand-rolled Task as it is.

If they move: core 0.2.1 is released and never edited, so the move is a core patch. Bird 94 ("Calendar sources keep undated todos via stamp") already cuts core 0.2.2 with `just bump core 0.2.1 0.2.2`; do the move after 94 lands, in the same unreleased 0.2.2 directories, rather than cutting a second patch.
