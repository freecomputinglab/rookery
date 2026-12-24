---
id: rookery-json-api-manifest-changes-whenever-any-a6b26b74
short-id: a6
title: JSON API manifest changes whenever any idea does
created-at: 2026-12-24T12:41:11+01:00
priority: 1
labels:
- austringer
deps: []
closed: true
closed-at: 2026-12-24T12:42:41+01:00
---
The viewer polls a search host through `manifest.json` alone (and a static host through manifest plus `index.json`). The manifest carries only count, kinds and capabilities (`with_search` in `tools/crates/server/src/app.rs`; core's export in `core/0.2.1/.marrow.typ` / `src/serial.typ`), and `index.json` holds only summaries. So an edit to an idea's title, tags, body or data that leaves count and kinds alone yields a 304 and the viewer never refreshes.

Touches: core/0.2.1/src/serial.typ (or .marrow.typ, wherever the manifest is built), core/0.2.1/readme.md ("JSON API"), tools/crates/api/src/lib.rs (Manifest), tools/crates/server/src/app.rs, tests

1. Add a `stamp` field to the manifest: a hash over every exported idea file's content (Typst side: a stable string hash you can compute in Typst, e.g. over the concatenated JSON; state the algorithm in the readme). If computing in Typst is impractical, the server's `with_search` computes it from the files it serves, and the static export uses the newest `created`/`updated` instead — say which in the readme.
2. `Manifest` in the api crate gains `stamp: Option<String>` (serde default) so old manifests still parse.
3. Server test: changing one idea file's body changes the manifest ETag.

VERIFY: core `just test`, `cd tools && just check` pass; `bd status <id>`.