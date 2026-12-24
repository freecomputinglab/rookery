---
id: rookery-recurrence-expansion-starts-near-the-05989cb1
short-id: '05'
title: Recurrence expansion starts near the window
created-at: 2026-12-24T12:45:22+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T12:45:59+01:00
---
`_expand` in `events/0.1.0/src/occur.typ` walks every period from the object's start to the window's end when a rule has no `until`/`count`, so a daily rule begun years ago costs one iteration per day (capped at 100000 periods).

Touches: events/0.1.0/src/occur.typ, events/0.1.0/test/occur.typ

1. When the rule has no `count`, jump to the first period whose start is within one period (by `frequency` and `interval`) before `from`, keeping alignment to the original start (e.g. for weekly interval 2, advance by whole multiples of 14 days).
2. Keep `count` rules walking from the start (they need the count).
3. Add a test: a daily rule starting 2000-01-01 with window 2026-03-01..2026-03-03 yields 3 instances, and the same for weekly interval 2 keeps the right parity.

VERIFY: `cd events/0.1.0 && just test` passes; `bd status <id>`.