---
id: rookery-expose-scrape-options-on-the-cli-7532fca2
short-id: '753'
title: Expose scrape options on the CLI
created-at: 2026-12-23T18:01:21+01:00
priority: 1
labels:
- feat-courses-import
- austringer
deps:
- blocked-by:rookery-catalog-sitemap-lookup-is-robust-and-5364e5f5
closed: true
closed-at: 2026-12-23T18:04:14+01:00
---
## Goal

`rookery-courses-import scrape` lets the operator narrow and pace a real scrape: by subject, with a request cap, a delay, a freshness window and a forced refresh. `ScrapeOptions` in `courses/import/crates/scrape/src/lib.rs` (`rg -n 'pub struct ScrapeOptions' courses/import/crates/scrape/src`) already supports all of these, but the CLI exposes only `--depth`. So every real run scrapes a whole term in one search, with no limit.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Cargo via `nix develop "path:$PWD" -c bash -c 'cd courses/import && just check'`.

Facts:
- `ScrapeOptions` fields: `subjects: Vec<String>` (empty means the whole term), `delay: Duration` (default 250 ms), `max_age: chrono::Duration` (default 7 days), `refresh: bool`, `limit: Option<usize>`. Read `impl Default for ScrapeOptions` for the defaults.
- The CLI `Scrape` subcommand is in `courses/import/crates/cli/src/cli.rs` (`rg -n 'Scrape' courses/import/crates/cli/src/cli.rs`).
- Fledgling's CLI exposes the same flags. Read-only reference: `/home/lox/code/_other/fledgling/crates/fledgling/src/cli.rs` (`rg -n 'delay|max.age|limit|subject' …`). Copy its flag names and help text.

## Steps

1. Add `--subject <S>` (repeatable), `--limit <N>`, `--delay-ms <MS>`, `--max-age-days <D>` and `--refresh` to `Scrape`. Each defaults to `ScrapeOptions::default()`'s value, so leaving a flag out changes nothing.
2. Map them onto `ScrapeOptions` where the command builds it.
3. Add a CLI test: a mock scrape with `--limit 1` details at most one section (`detailed 1` in the summary line, or assert on `ScrapeSummary`).
4. Add the flags to the "Scraping politely" section of `courses/import/README.md`, one line each.

## Touches

Touches: courses/import/crates/cli/src/cli.rs, courses/import/README.md

## Done when

`just check` in `courses/import` exits 0. `just run --mock scrape --help` lists the five flags.