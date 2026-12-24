---
id: rookery-export-test-covers-a-spaced-tag-name-9872a3aa
short-id: '987'
title: Export test covers a spaced tag name
created-at: 2026-12-24T12:33:51+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T14:37:02+01:00
---
`core/0.2.1/test/api-names/` (the rheo fixture checked in `core/0.2.1/Justfile`'s `test` recipe) has ideas `cafe notes` and `a/b` but no tags, so `rookery/api/tags/<segment>.json` naming through `_api-segment` is never exercised on disk.

Touches: core/0.2.1/test/api-names/content/index.typ, core/0.2.1/Justfile

1. Give one fixture idea a tag `open bug`.
2. In the recipe, add `test -f` for `.../rookery/api/tags/open bug.json` beside the two idea checks.

VERIFY: `cd core/0.2.1 && just test` passes; `bd status <id>`.