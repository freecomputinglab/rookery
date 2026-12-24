---
id: rookery-comments-and-example-readme-name-the-111c461a
short-id: '11'
title: Comments and example readme name the current packages
created-at: 2026-12-24T12:38:40+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T12:39:07+01:00
---
Meetings now live in `@rookery/events`, but comments still point at `@rookery/meetings`: `cfps/0.2.2/src/cfp.typ` lines ~21 and ~69, `cfps/0.2.2/Justfile` line ~9. And `example/readme.md` line 3 says "all nine `@rookery` packages" though `example/content/_lib/rookery.typ` imports ten.

Touches: cfps/0.2.2/src/cfp.typ, cfps/0.2.2/Justfile, example/readme.md

1. Point the three comments at `@rookery/events`' meeting (`meetings(..)`, `.event-fields`), or drop the comparison if it no longer holds — check `events/0.1.0/src/meeting.typ` and `src/event.typ`.
2. Make the example readme count match the imports in `_lib/rookery.typ`.

VERIFY: `cd cfps/0.2.2 && just test` passes; `bd status <id>`.