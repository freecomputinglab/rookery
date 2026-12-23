---
id: rookery-importer-fose-and-nyu-eaf92c4e
short-id: ea
title: Importer FOSE and NYU
created-at: 2026-12-23T15:10:16+01:00
priority: 2
labels:
- feat-courses-import
deps:
- blocked-by:rookery-importer-record-writer-33528a7e
closed: true
closed-at: 2026-12-23T17:54:58+01:00
---
## Goal

Give the course importer (`courses/import/`, Rust) its first real registrar: the generic CourseLeaf "FOSE" class-search client, plus NYU configured on it. Ported from fledgling, with fledgling's recorded fixtures, so tests stay offline.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Preconditions: `courses/import/crates/registrar/` (trait `Registrar`, `rg -nF 'pub trait Registrar' courses/import/crates`) and the CLI's `save` command (`rg -n 'Save' courses/import/crates/cli/src`) exist. If not, stop and report.

Source to port (read-only): `/home/lox/code/_other/fledgling/crates/fose/` (`src/{lib,parse,http,robots}.rs`, `tests/{parse,robots,live}.rs`, `tests/fixtures/{nyu-class-search.html,nyu-details-2912.json,nyu-robots.txt,nyu-search-calculus.json,nyu-search-calculus-9999.json}`) and `/home/lox/code/_other/fledgling/crates/nyu/src/lib.rs` (`BASE_URL = https://bulletins.nyu.edu/class-search/`, `config()`, `registrar()`; also `catalog_config()`, which a later bird ports — leave it out here).

Key behaviour to keep: `FoseRegistrar` POSTs JSON to `{base_url}api/` (`post(route, body)`); `parse_search`/`parse_details` parse JSON, `parse_terms` parses the class-search HTML; `bulk_access` fetches `{origin}/robots.txt` via `robots_access` (404/410 → Allowed; a challenge page, any other non-2xx, or a network error → Unknown) and evaluates it with `robots::evaluate`. The HTTP client sends fledgling's `USER_AGENT`; rename the product token to `rookery-courses-import` and keep the rest of the string's shape (do not put any personal email or name in it).

## Steps

1. Add `reqwest`, `scraper` (versions from fledgling's root `Cargo.toml` `[workspace.dependencies]`) to `courses/import/Cargo.toml`'s workspace deps.
2. `courses/import/crates/fose/` (package `rookery-courses-fose`): port the four src files and three test files with fixtures, renaming crate references. `tests/live.rs` stays `#[ignore]`.
3. `courses/import/crates/nyu/` (package `rookery-courses-nyu`): port `BASE_URL`, `config()`, `registrar()`.
4. CLI: register NYU in the registry alongside the mock (the mock stays behind `--mock`; without `--mock` the registry holds NYU). Follow fledgling's `crates/fledgling/src/registry.rs` `build`.

## Non-goals

- No catalog (sitemap/subject page) source, no bulk scrape, no robots overrides file.
- No response cache (fledgling's `cache` crate is not ported).
- Never hit the network in `just check`.

## Verify

From the repo root:

```
nix develop "path:$PWD" -c bash -c 'cd courses/import && just check'
```

exits 0, and its output lists the ported fose parse and robots tests as passing (`cargo test` prints `test result: ok` per test binary, and none for `live` beyond `ignored`).

Touches: courses/import/Cargo.toml, courses/import/crates/fose/, courses/import/crates/nyu/, courses/import/crates/cli/