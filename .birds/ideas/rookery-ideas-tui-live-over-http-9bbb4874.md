---
id: rookery-ideas-tui-live-over-http-9bbb4874
short-id: 9b
title: TUI over HTTP, incremental
created-at: 2026-12-23T15:21:35+01:00
priority: 2
labels:
- feat-tui
deps:
- blocked-by:rookery-rookery-server-json-api-936e971d
- blocked-by:rookery-json-api-paths-survive-a-plain-static-46276b10
closed: true
closed-at: 2026-12-24T12:40:34+01:00
---
## Goal

Let the rookery viewer (`rookery-tui`, in the `tools/` workspace) read ideas LIVE ON THE WIRE, incrementally. Point it at a site URL. If the host is a `rookery-server` (it advertises `"search"`), each search goes to the server and only one page of matching summaries comes back. If the host is static (e.g. Netlify), the viewer downloads `index.json` once and filters locally. In both cases a full idea is fetched only when its details are opened, and the viewer re-polls politely to stay current.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Preconditions (stop and report if false): `tools/crates/server` exists, and the api crate has the `Page` and `Manifest` types (`rg -n 'struct Page|struct Manifest' tools/crates/api/src`). The contract is in `core/0.2.1/readme.md`, section "JSON API": read it first.

Source to port (read-only): `/home/lox/code/_other/fledgling/crates/subscribe/src/lib.rs`, a polite poller: `trait Fetch` (a mockable GET, ~line 144); `http_client()` (a `USER_AGENT`, 30 s timeout); `MAX_FEED_BYTES` = 10 MiB; conditional GETs via stored `etag`/`last_modified`; its robots check (`robots(fetch, url)`). Use `reqwest` with `default-features = false, features = ["json", "rustls-tls", "blocking"]` (the TUI has no async runtime; fetch on a worker thread so the UI never blocks). The user agent's product token is `rookery-tui`; never put a person's name or email in it.

## Steps

1. `Source::Http(Url)` implementing the tui's `Source` trait. `main` picks it for `http://`/`https://` arguments. The URL is a site base: join `rookery/api/...` without doubling slashes. A URL ending in `rookery/api/` or `rookery/api/manifest.json` is accepted too.
2. Start-up: GET `manifest.json`. With `"search"`: the list comes from `GET rookery/api/ideas?q=<query>&limit=200&offset=<n>`. Re-query when the search text changes, debounced 250 ms, and discard replies to superseded queries using a request id (fledgling's TUI has this guard: `search_req` in `/home/lox/code/_other/fledgling/crates/fledgling/src/tui/app.rs`). Fetch the next page when the cursor comes within 20 rows of the end; show `shown/total` in the status line. Without `"search"`: GET `index.json` once and filter locally with `matches_summary`, as the local source does.
3. Details: GET `rookery/api/ideas/<segment>.json` on open, using `rookery-api`'s `segment` and caching by name.
4. Polling: re-GET the manifest (and, for static hosts, `index.json`) with `If-None-Match`/`If-Modified-Since`. A 304 changes nothing but "last checked"; a change refreshes the list and keeps the cursor on the same name. Interval `--interval <secs>`: default 30 s with a 5 s minimum for remote hosts, default 1 s with no minimum for loopback (`localhost`, `127.0.0.1`, `::1`). The loopback case is the live-editing loop: `rheo watch` rebuilding, with `rookery-server` (or rheo's own watch server) serving the build. `R` forces a reload; add `("R", "reload now")` to `BINDINGS` after `?`.
5. Limits and manners: cap every body at 10 MiB and report an oversize one as an error. Before the first request, GET `<origin>/robots.txt` once: a `Disallow` covering `rookery/api/` → refuse with a clear message; 404 → allowed. Errors keep what is on screen and show in the status line.
6. Tests, offline via a `Fetch` test double: base-URL join; a search host sends `q` (with `+` percent-encoded) and pages; a static host loads `index.json` once and filters locally; details fetch exactly one idea file; a 304 keeps the list; an oversize body is rejected; robots disallow refuses; loopback vs remote default intervals. A live test against a real `rookery-server` started on a free port in the test is fine if it binds only to 127.0.0.1; a test against an external site is `#[ignore]` and runs via a new `tools/Justfile` recipe `live` (`cargo test --workspace -- --ignored`).
7. `tools/README.md`: a "Live" section showing both static and server URLs.

## Non-goals

- No Atom parsing (the viewer reads the JSON API, not feeds).
- No authentication (a site behind basic auth is out of scope for now; say so in the README), no disk cache, no writes.
- No network outside loopback in `just check`.

## Verify

From the repo root:

```
nix develop "path:$PWD" -c bash -c 'cd tools && just check'
```

exits 0 with the new client tests run, and any external live test reported as ignored.

Touches: tools/Cargo.toml, tools/crates/tui/, tools/Justfile, tools/README.md
## Note on sources

`/home/lox/code/_other/fledgling` is not checked out on every machine. If it is absent, treat the fledgling reference as a description only, and take dependency versions from `tools/Cargo.toml` (the workspace the ideas TUI created) or `courses/import/Cargo.toml`.
