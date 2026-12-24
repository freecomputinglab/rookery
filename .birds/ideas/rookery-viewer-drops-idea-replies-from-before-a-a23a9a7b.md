---
id: rookery-viewer-drops-idea-replies-from-before-a-a23a9a7b
short-id: a23a9
title: Viewer drops idea replies from before a change
created-at: 2026-12-24T12:41:11+01:00
priority: 1
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T12:42:12+01:00
---
`App::apply_event` in `tools/crates/tui/src/app.rs`, the `Event::Changed(at)` arm, clears `self.cache` but not the pending-idea set, so an idea request in flight when the site changes can come back with stale data and be cached. Also `tools/README.md` "Running the viewer" (~line 44) says "Both kinds of source are polled once a second", now only the default given `--interval`.

Touches: tools/crates/tui/src/app.rs, tools/README.md

1. Tag idea requests with a generation counter bumped on `Changed`; drop replies from an older generation (or clear pending and ignore replies not pending).
2. Add an app test: request idea, apply `Changed`, deliver the old reply; it is not cached.
3. Reword the README line to say the default interval and point at `--interval`.

VERIFY: `cd tools && just check` passes; `bd status <id>`.