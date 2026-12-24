---
id: rookery-core-writes-non-duration-scalars-as-9ea7c7a6
short-id: 9ea
title: Core writes non-duration scalars as JSON, not Typst repr
created-at: 2026-12-24T12:28:03+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T12:33:35+01:00
---
`_json-value` in `core/0.2.1/src/serial.typ` (the `t == symbol or t == label ...` line) turns `length`, `angle`, `ratio`, `fraction`, `color`, `symbol`, `label` and `version` into `repr(v)` — Typst syntax, not a stable JSON shape. Durations are already ISO 8601.

Touches: core/0.2.1/src/serial.typ, core/0.2.1/test/units.typ

1. Give each a stable string: `version` as `str(v)` ("0.2.1"), `label` as `str(v)`, `symbol` as `str(v)`, `color` as `v.to-hex()`; for `length`/`angle`/`ratio`/`fraction` keep `repr(v)` but say in the comment that it is Typst unit syntax ("12pt", "45deg", "50%", "1fr") by design.
2. Add unit asserts for `version`, `label` and `color`.

VERIFY: `cd core/0.2.1 && just test` passes; `bd status <id>`.