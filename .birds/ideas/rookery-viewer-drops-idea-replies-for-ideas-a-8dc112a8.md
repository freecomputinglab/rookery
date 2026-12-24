---
id: rookery-viewer-drops-idea-replies-for-ideas-a-8dc112a8
short-id: 8d
title: Viewer drops idea replies for ideas a reload changed
created-at: 2026-12-24T12:42:22+01:00
priority: 0
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T14:36:18+01:00
---
`App::apply_load` in `tools/crates/tui/src/app.rs` evicts cached details for changed ideas, but a request for one of those names already in `pending` can return old content and be cached. `Event::Changed` already handles this by moving pending names into `stale`.

Touches: tools/crates/tui/src/app.rs

1. In `apply_load`, for each changed name in `pending`, move it to `stale` (same as the `Event::Changed` arm).
2. Add a test mirroring `an_idea_reply_from_before_a_change_is_not_cached` but via a `Load` that lists the name as changed.

VERIFY: `cd tools && just check` passes; `bd status <id>`.