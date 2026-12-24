---
id: rookery-feed-item-titles-have-a-regression-check-3da9f0db
short-id: 3da
title: Feed item titles have a regression check
created-at: 2026-12-24T12:41:34+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T14:37:41+01:00
---
The `<feeds:item>` beacon title in `core/0.2.1/.marrow.typ` now resolves refs live (`_rec-label(rec, _ref-text-live, fallback: slug)`), but only a manual example build checks it: no test greps a built feed.

Touches: example/Justfile (or a new example/check.sh), root Justfile if it walks example checks

1. After the example's `rheo compile . --html`, grep `build/html/tags/meeting.xml`: fail on `Meeting with ,`, require `Meeting with Ines Calder`.

VERIFY: the new check passes on the current tree and fails if the beacon title reverts to `rec.label`; `bd status <id>`.