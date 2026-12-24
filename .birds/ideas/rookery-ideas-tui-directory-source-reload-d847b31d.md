---
id: rookery-ideas-tui-directory-source-reload-d847b31d
short-id: d84
title: Loose idea dirs + reload
created-at: 2026-12-23T15:21:35+01:00
priority: 2
labels:
- feat-tui
deps:
- blocked-by:rookery-ideas-tui-2a331316
closed: true
closed-at: 2026-12-24T10:51:49+01:00
---
## Goal

Let the rookery idea tools (`tools/` workspace) read a directory of LOOSE serialized idea files as well as the static API export, and keep either kind of local source current while running. Typical loose input is the course importer's output tree (`<out>/<school>/<term>/<slug>.json`, one `@rookery/courses` idea per file) or a hand-kept folder of idea JSON. The loader goes in the shared `rookery-api` crate, because the server bird reuses it.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Precondition: `tools/crates/api` and `tools/crates/tui` exist, and the tui has a `Source` trait with a `Local` implementation (`rg -n 'trait Source' tools/crates`). If not, stop and report.

Facts:
- A serialized idea (core schema `core/0.2.1/schema.json`) is an object with a string `name` and an object `tags`. Course files also carry `"$schema"` and `data`. The API contract (core readme "JSON API") is the other local shape: a dir containing `rookery/api/index.json`.
- The importer writes non-idea JSON next to records: `robots-overrides.json`, `lastmod.json`, `subscriptions.json`. Skip them silently.
- Live reload in birds is polling, not file watching: `/home/lox/code/_tangled/fcl.ohrg.org/birds/src/watch/refresh.rs` (`spawn`, `load_views`, `REFRESH_INTERVAL` = 1 s) runs a background thread that reloads and sends the result to the UI loop. Copy that shape. No `notify` crate.

## Steps

1. In `rookery-api`: `pub struct Corpus { ideas: BTreeMap<String, (Idea, PathBuf)>, skipped: usize, duplicates: usize }` and `Corpus::load_dir(path)`. It walks recursively with std `read_dir`, skipping `target/`, hidden dirs and symlinked dirs, and parses every `*.json`: a single idea contributes itself; anything else counts as skipped. Duplicate names: keep the first in path order, count the rest. Also `Corpus::load_export(path)`, which reads every `rookery/api/ideas/*.json` of a static export. Add `Corpus::summaries()` and `Corpus::idea(name)`.
2. In `rookery-tui`: `Source::Dir(PathBuf)`, backed by `Corpus::load_dir`. `main` picks it when the path is a directory without `rookery/api/index.json` (or `api/index.json`). The existing export source stays.
3. Refresh for both local sources: a background thread reloads every 1 s and sends `(summaries, stats, loaded_at)` over a channel. For an export it re-reads `index.json` only when its modification time changed; for a loose dir it reloads every tick. The UI swaps the result in and keeps the cursor on the idea with the SAME name (else the nearest index). It keeps the search text and pane state, and drops cached details of changed ideas.
4. Status line: source path, idea count, skipped/duplicate counts when non-zero, time of last successful load. A failed reload keeps the previous ideas and shows the error.
5. Details pane: for a loose dir, show the source file path of the selected idea.
6. Tests: fixture dir `tools/crates/api/tests/fixtures/tree/` with two course-shaped idea files in nested dirs, one `lastmod.json`, one malformed JSON, and a duplicate name. Assert counts (ideas, skipped, duplicates) and order. A tui reducer test that a reload preserves selection by name.

## Non-goals

- No HTTP, no server (later birds).
- No `notify`/inotify; polling only.
- No writes.

## Verify

From the repo root:

```
nix develop "path:$PWD" -c bash -c 'cd tools && just check'
```

exits 0 with the new loader and reload tests run.

Touches: tools/crates/api/, tools/crates/tui/, tools/README.md