---
id: rookery-decide-whether-registrar-dropped-453118d5
short-id: '45'
title: Decide whether registrar-dropped meetings and description clear
created-at: 2026-12-24T12:26:52+01:00
priority: 1
labels:
- austringer
- human
deps: []
closed: true
closed-at: 2026-12-24T12:33:21+01:00
---
Registrar-owned course tags now clear when the registrar stops sending them (`merge_from_registrar`, `courses/import/crates/record/src/file.rs`). The `data` fields in the same function (name, description, meetings, `registrar_extra`) still keep the old value when the fresh one is empty, so a rescheduled section whose meetings vanish keeps stale meetings.

Decide, per field: clear when the fresh file has `details_fetched_at` (as `course-url` does), or keep. Meetings is the likely candidate. Then apply it in the `data` block and add a record test.
## Decision

Meetings and description clear only when the fresh file has `details_fetched_at` (the same rule `course-url` follows); a summary-only import keeps them. Touches: courses/import/crates/record/src/file.rs (`merge_from_registrar`, its doc comment), courses/import/crates/record/tests/dates.rs or a new record test. VERIFY: `cd courses/import && just check`.

The operator confirmed this bird for an agent.
