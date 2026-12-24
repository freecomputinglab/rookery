---
id: rookery-events-tests-resolve-rookery-from-their-8888148d
short-id: '88'
title: Events tests resolve rookery from their own checkout
created-at: 2026-12-24T12:26:34+01:00
priority: 2
labels:
- austringer
deps:
- blocked-by:rookery-flights-test-their-own-rookery-not-the-3ac988a5
- blocked-by:rookery-events-package-and-kind-7b2b02cb
closed: true
closed-at: 2026-12-24T12:32:55+01:00
---
The package Justfiles that run `typst compile`/`typst query` start with
`export XDG_CACHE_HOME := \`../../scripts/scratch-cache.sh\`` so `@rookery/*` resolves to the checkout the recipe runs in. `events/0.1.0/Justfile` was written in parallel and lacks it.

Touches: events/0.1.0/Justfile

1. Add the same comment line and export line at the top of `events/0.1.0/Justfile`, copying `timeline/0.2.1/Justfile`'s first two lines.

VERIFY: `cd events/0.1.0 && just test` passes; `bd status <id>`.