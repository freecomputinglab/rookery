---
id: rookery-tools-keep-unknown-idea-fields-and-name-65afde7c
short-id: '65'
title: Tools keep unknown idea fields and name the core schema once
created-at: 2026-12-24T10:56:53+01:00
priority: 0
labels:
- feat-tui
- austringer
deps: []
closed: true
closed-at: 2026-12-24T10:57:39+01:00
---
## Goal

`rookery-api`'s `Idea` round-trips fields it does not name, and the core schema id lives in one place in the tools.

Paths are relative to the project root.

## Facts

- `tools/crates/api/src/lib.rs`, `pub struct Idea` (~line 81) has no catch-all field, so re-serializing an idea drops unknown fields. `rookery-server`'s `full=true` search results go through it (`tools/crates/server/src/app.rs`).
- `tools/crates/server/src/app.rs` ~line 29: `const CORE_SCHEMA: &str = "https://tangled.org/fcl.ohrg.org/rookery/core/0.2.1/schema.json";`. It is the manifest fallback (~line 375).

## Steps

1. Add `#[serde(flatten)] pub extra: serde_json::Map<String, serde_json::Value>` to `Idea`, and do the same for `Summary` if it has no catch-all. Fix any struct literals that break.
2. Move the core schema id to a `pub const CORE_SCHEMA_ID` in `rookery-api` (`lib.rs`) and use it from the server.
3. Add an api test: an idea JSON with an unknown top-level field survives deserialize → serialize.

## Touches

Touches: tools/crates/api/src/lib.rs, tools/crates/server/src/app.rs, tools/crates/tui/src/

## Verify

1. From the project root, `nix develop "path:$PWD" -c bash -c 'cd tools && just check'` exits 0.