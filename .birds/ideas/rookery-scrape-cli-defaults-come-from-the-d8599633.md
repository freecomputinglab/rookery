---
id: rookery-scrape-cli-defaults-come-from-the-d8599633
short-id: d859
title: Scrape CLI defaults come from the library
created-at: 2026-12-23T18:04:30+01:00
priority: 0
labels:
- feat-courses-import
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:46:02+01:00
---
## Goal

The `scrape` CLI's defaults cannot drift from `ScrapeOptions::default()`, and `--subject` is covered by a test.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`; edit `courses/import/crates/cli/src/cli.rs` only. Cargo via `nix develop "path:$PWD" -c bash -c 'cd courses/import && just check'`.

Facts: `Command::Scrape` in `cli.rs` (`rg -n 'delay_ms|max_age_days' courses/import/crates/cli/src/cli.rs`) declares `default_value_t = 250` and `= 7`. These are copies of `ScrapeOptions::default()`'s `delay` and `max_age` in `courses/import/crates/scrape/src/lib.rs`.

## Steps

1. Make `delay_ms` and `max_age_days` `Option<u64>` with no clap default. Start from `ScrapeOptions::default()` and override only when `Some`. In the help text say the default comes from the library, or print it via `ScrapeOptions::default()` in a `long_help` if that is simple.
2. Add a CLI test: a mock scrape with one `--subject` asserts the summary's listed count equals that subject's sections in `MockRegistrar::sample()`.

## Touches

Touches: courses/import/crates/cli/src/cli.rs

## Done when

`just check` in `courses/import` exits 0, and `rg -n 'default_value_t = (250|7)' courses/import/crates/cli/src/cli.rs` prints nothing.