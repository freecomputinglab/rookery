---
id: rookery-an-export-test-writes-a-spaced-idea-f8195963
short-id: f81
title: An export test writes a spaced idea name to disk
created-at: 2026-12-24T12:27:43+01:00
priority: 1
labels:
- austringer
deps:
- blocked-by:rookery-json-api-paths-survive-a-plain-static-46276b10
closed: true
closed-at: 2026-12-24T12:33:40+01:00
---
The JSON API now writes `ideas/<name>.json` with plain names (unsafe characters as `~XX`, rule in `_api-segment`, `core/0.2.1/src/serial.typ`). Only the string function is unit-tested; nothing checks that a real rheo export writes `cafe notes.json` or `a~2Fb.json` through `asset()` (`core/0.2.1/.marrow.typ`, the `api + "ideas/"` call).

Touches: core/0.2.1/test/ (new fixture project), core/0.2.1/Justfile

1. Add a tiny rheo project under `core/0.2.1/test/` with ideas named `cafe notes` and `a/b`.
2. Add a `just test` step that `rheo compile`s it and asserts `ideas/cafe notes.json` and `ideas/a~2Fb.json` exist in the output.

VERIFY: `cd core/0.2.1 && just test` passes; `bd status <id>`.