---
id: rookery-unit-test-the-catalog-sitemap-robots-2004ac3f
short-id: '200'
title: Unit-test the catalog sitemap robots decision
created-at: 2026-12-23T18:02:44+01:00
priority: 0
labels:
- feat-courses-import
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:47:23+01:00
---
## Goal

The rule "use the sitemap's lastmod only when robots.txt allows the sitemap URL" is unit-tested without the network.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Cargo via `nix develop "path:$PWD" -c bash -c 'cd courses/import && just check'`.

Facts: the `Command::Catalog` arm in `courses/import/crates/cli/src/cli.rs` (`rg -n 'sitemap_access' courses/import/crates/cli/src/cli.rs`) calls `CatalogSource::sitemap_access()` (returns a `BulkAccess`: `Allowed`, `Disallowed`, `Unknown`). It fetches the sitemap only on `Allowed`, and otherwise prints one line and fetches the page without the lastmod shortcut. Nothing tests that branch.

## Steps

1. Extract a pure function next to `should_fetch` in `courses/import/crates/catalog/src/lib.rs`, e.g. `fn use_sitemap(access: &BulkAccess) -> Result<(), String>`, where `Err` carries the skip message. The CLI arm calls it.
2. Unit tests: `Allowed` gives `Ok`; `Disallowed` and `Unknown` give `Err` with a message naming the reason.

## Touches

Touches: courses/import/crates/catalog/src/lib.rs, courses/import/crates/cli/src/cli.rs

## Done when

`just check` in `courses/import` exits 0 with the new tests.