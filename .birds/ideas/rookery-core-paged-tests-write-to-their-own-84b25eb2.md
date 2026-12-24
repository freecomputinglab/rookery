---
id: rookery-core-paged-tests-write-to-their-own-84b25eb2
short-id: '84'
title: Core paged tests write to their own temp directory
created-at: 2026-12-24T12:27:43+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T12:28:44+01:00
---
`core/0.2.1/Justfile`'s paged-* test lines compile to fixed `/tmp/rookery-paged-*.pdf`, so two flights running core's tests at once overwrite each other's PDFs mid-check.

Touches: core/0.2.1/Justfile

1. In that recipe, create `tmp := \`mktemp -d\`` (or a shell `d=$(mktemp -d)` inside a shebang recipe) and write each PDF there; remove it at the end.

VERIFY: `cd core/0.2.1 && just test` passes; `bd status <id>`.