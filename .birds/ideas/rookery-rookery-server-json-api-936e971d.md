---
id: rookery-rookery-server-json-api-936e971d
short-id: '93'
title: rookery-server JSON API
created-at: 2026-12-23T15:29:09+01:00
priority: 2
labels:
- feat-tui
deps:
- blocked-by:rookery-ideas-tui-directory-source-reload-d847b31d
closed: true
closed-at: 2026-12-24T10:56:23+01:00
---
## Goal

Add `rookery-server` (`tools/crates/server`): a small HTTP server that serves a rookery site and its JSON API, and adds the one thing static files cannot do, a search endpoint. With it, the `rookery-tui` client asks for just the ideas matching a query instead of downloading every summary. Without it, the same site still works from any static host, because the server serves exactly the static API paths too.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Preconditions (stop and report if false): `tools/crates/api` exposes `Corpus::load_export`, `Corpus::load_dir`, `SearchQuery::parse` and `matches_idea` (`rg -n 'fn load_export|fn load_dir|fn matches_idea' tools/crates/api/src`, three hits). The JSON API contract is in `core/0.2.1/readme.md`, section "JSON API": read it; this bird implements its server-only part.

## The server

`rookery-server <path> [--bind 127.0.0.1:7878]`. `<path>` is either a built site dir (one containing `rookery/api/index.json`, e.g. rheo's HTML build output) or a dir of loose idea JSON files (e.g. the course importer's output), told apart the same way `rookery-tui` does.

- Static: `GET` of any file under a site dir serves it (so the HTML site and the static API both work). Use `tower-http`'s `ServeDir`.
- For a loose dir, the static API paths are synthesized in memory from the `Corpus`: `rookery/api/manifest.json`, `index.json`, `ideas/<name>.json`, `tags/<tag>.json`, with the contract's percent-encoded segments.
- `rookery/api/manifest.json` always reports capabilities `["index", "idea", "tag", "search"]`. For a site dir it is the file's content with `"search"` added.
- `GET /rookery/api/ideas?q=&limit=&offset=&full=`: filter with `SearchQuery::parse(q)` and `matches_idea`, order by name, and page by `offset`/`limit` (default 100, max 1000, larger is clamped). Return `Page` with Summaries, or full ideas when `full=true`. Bad parameters return 400 with a JSON `{"error": ".."}`.
- Every JSON response carries an `ETag` (a hash of the body) and honours `If-None-Match` with 304.
- Reload: every 1 s, check whether `rookery/api/index.json`'s modification time changed (site dir), or reload the loose dir, and swap the in-memory corpus atomically (`Arc` + `RwLock`, or `arc-swap`). This makes `rheo watch <project> --html` plus `rookery-server <its build dir>` a live editing loop: rheo rebuilds, the server picks it up, and the TUI sees it.
- Logs one line per request to stderr. Binds to loopback by default; binding elsewhere needs an explicit `--bind`.

Stack: `axum` (0.8), `tokio` (from fledgling's workspace deps: `/home/lox/code/_other/fledgling/Cargo.toml`), `tower-http` with the `fs` feature, `tower` for tests. Add them to `tools/Cargo.toml` `[workspace.dependencies]`.

## Steps

1. `tools/crates/server` (package `rookery-server`, `[[bin]] name = "rookery-server"`) with `src/main.rs` (clap args, bind, serve) and `src/app.rs` (`fn router(state) -> axum::Router`, so tests drive it without a socket).
2. Implement the routes and reload above.
3. Tests with `tower::ServiceExt::oneshot` against `router(..)`. Use the tui crate's static export fixture (copy it to `tools/crates/server/tests/fixtures/site/` rather than reaching across crates) and the api crate's loose `tree/` fixture, copied the same way. Assert:
   - the manifest contains `"search"`;
   - `?q=%2Bschool-nyu` (that is `+school-nyu`) returns only the NYU idea(s), with the right `total`;
   - `limit=1&offset=1` pages;
   - a second request with the returned `ETag` in `If-None-Match` gets 304;
   - `ideas/<name>.json` is served for the loose dir.
4. `tools/Justfile`: add `server *ARGS` (`cargo run -p rookery-server -- {{ARGS}}`). `tools/README.md`: a "Server" section with the live loop (`rheo watch <project> --html` in one terminal, `just server <build dir>` in another, `just tui http://127.0.0.1:7878/` in a third, the last once the HTTP client bird lands) and the endpoint list.

## Non-goals

- No writes, no auth, no TLS (put it behind a proxy if needed).
- No change to the static export format; anything the server needs that the contract lacks is a report, not an edit to core.
- The TUI's HTTP client is the next bird.

## Verify

From the repo root:

```
nix develop "path:$PWD" -c bash -c 'cd tools && just check'
```

exits 0 with the router tests run.

Touches: tools/Cargo.toml, tools/crates/server/, tools/Justfile, tools/README.md
## Note on sources

`/home/lox/code/_other/fledgling` is not checked out on every machine. If it is absent, treat the fledgling reference as a description only, and take dependency versions from `tools/Cargo.toml` (the workspace the ideas TUI created) or `courses/import/Cargo.toml`.
