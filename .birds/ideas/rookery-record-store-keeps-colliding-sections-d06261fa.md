---
id: rookery-record-store-keeps-colliding-sections-d06261fa
short-id: d06
title: Record store keeps colliding sections apart
created-at: 2026-12-23T17:53:26+01:00
priority: 3
labels:
- feat-courses-import
- austringer
deps: []
closed: true
closed-at: 2026-12-23T17:54:46+01:00
---
## Goal

Two course sections whose names slugify to the same file path are saved to two files, not one overwriting the other; and the importer's schema test checks `format` (date-time, date) as well as structure.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`; edits in `courses/import/crates/record/` only. NixOS: cargo from the repo flake (`nix develop "path:$PWD" -c bash -c 'cd courses/import && just check'`).

Facts:
- `Store::save` in `courses/import/crates/record/src/store.rs` (`rg -n 'fn save|fn path_for' courses/import/crates/record/src/store.rs`) writes to `path_for(file)` unconditionally, merging with whatever is there.
- Fledgling's answer (read-only): `/home/lox/code/_other/fledgling/crates/store/src/store.rs`, `fn resolve` (`rg -n 'fn resolve' -A40 …`): reuse a path whose record has the same registrar key, else suffix the stem `-2`, `-3`, … until free or matching.
- The schema test is in `courses/import/crates/record/tests/record.rs`; jsonschema 0.30 checks `format` only when asked (`should_validate_formats(true)` on the options builder — confirm the exact method in the crate source under `~/.cargo/registry/src/*/jsonschema-0.30*/`).

## Steps

1. In `Store::save`, before merging, resolve the target path: if the file at `path_for` exists and its `data.registrarKey` (or the record's key field, whatever `CourseRecord` names it: `rg -n 'registrar_key|registrarKey' courses/import/crates/record/src`) differs from the new record's, try `<stem>-2.json`, `-3`, … and use the first that is absent or has the same key. A record with no key keeps today's behaviour.
2. Test: save two records with the same code/section but different keys; assert two files exist and each keeps its own key; re-saving the first updates the first file, not a new `-3`.
3. Turn on format validation in the schema test and fix any fixture value it then rejects.

## Touches

Touches: courses/import/crates/record/src/store.rs, courses/import/crates/record/tests/record.rs

## Done when

`just check` in `courses/import` exits 0 with the new tests, and setting a fixture's `fetchedAt` to `"not-a-date"` makes the schema test fail (revert after).