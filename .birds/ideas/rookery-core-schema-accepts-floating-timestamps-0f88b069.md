---
id: rookery-core-schema-accepts-floating-timestamps-0f88b069
short-id: 0f8
title: Core schema accepts floating timestamps
created-at: 2026-12-24T10:46:36+01:00
priority: 2
labels:
- feat-idea-kinds
- austringer
deps: []
closed: true
closed-at: 2026-12-24T10:47:21+01:00
---
## Goal

Core's own schema accepts the timestamps core writes. `_date-to-json` in `core/0.2.1/src/serial.typ` emits floating local time (`YYYY-MM-DDTHH:MM:SS`, no `Z`), but `core/0.2.1/schema.json` requires a trailing `Z`, so any idea created with a time fails validation against core's schema.

Paths are relative to the project root.

## Facts

- `core/0.2.1/schema.json`, `properties.created.pattern` (~line 20): `^\\d{4}-\\d{2}-\\d{2}(T\\d{2}:\\d{2}:\\d{2}Z)?$`; its `description` says RFC 3339 with `Z`. Search for any other `Z)?$` pattern in the same file and fix it the same way.
- `timeline/0.2.1/schema.json` already uses `(T\\d{2}:\\d{2}:\\d{2})?$` — match it.
- `core/0.2.1/readme.md` ~line 114, JSON API section: Summary is described as "the full idea minus tag values, `from`, `descends`, `body`, `data`" — `idea-summary` also drops `$schema`.
- `core/0.2.1/test/events.typ` mints the events `just validate-schemas` checks; both currently use date-only `created`, which is why validation passes.

## Steps

1. Change the pattern(s) to `(T\\d{2}:\\d{2}:\\d{2})?$` and the description to say floating local time (no offset).
2. Give one of the notes in `core/0.2.1/test/events.typ` a `created` datetime with a time, so `validate-schemas` covers it.
3. Add `$schema` to the readme's "minus" list.

## Touches

Touches: core/0.2.1/schema.json, core/0.2.1/test/events.typ, core/0.2.1/readme.md

## Verify

1. `just validate-schemas` at the root exits 0 and lists the core events as valid.
2. `cd core/0.2.1 && just test` prints "units OK".