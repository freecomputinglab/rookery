---
id: rookery-importer-catalog-source-97750783
short-id: '97'
title: Importer catalog source
created-at: 2026-12-23T15:10:16+01:00
priority: 1
labels:
- feat-courses-import
deps:
- blocked-by:rookery-importer-fose-and-nyu-eaf92c4e
closed: true
closed-at: 2026-12-23T17:57:01+01:00
---
## Goal

Port fledgling's CourseLeaf *catalog* source into the course importer (`courses/import/`, Rust). This is the second way to get course data: subject pages listed in a school's `sitemap.xml`, rather than the live class-search API. It lets a school's whole catalog be read from static pages, with `lastmod` from the sitemap.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Preconditions: `courses/import/crates/fose/` exists and exposes the robots/http helpers (`rg -n 'pub (async )?fn robots_access' courses/import/crates/fose`, one hit). If not, stop and report.

Source to port (read-only): `/home/lox/code/_other/fledgling/crates/catalog/` (`src/{lib,parse}.rs`: `CatalogConfig`, `CatalogSource` with `access()` (robots via fose http), `lastmod`, `fetch_subject`; `parse_subject_page`, `sitemap_lastmod`; `tests/{parse,record}.rs`; `tests/fixtures/{nyu-mcc_ue.html,nyu-sitemap.xml}`), `crates/nyu/src/lib.rs` `catalog_config()` (base `https://bulletins.nyu.edu/`, subject path `courses/{subject}/`, sitemap `sitemap.xml`), and the `Catalog` command in `crates/fledgling/src/cli.rs` (`rg -n 'Command::Catalog' /home/lox/code/_other/fledgling/crates/fledgling/src/cli.rs`), including how it stores `lastmod.json`.

## Steps

1. `courses/import/crates/catalog/` (package `rookery-courses-catalog`): port src and tests with fixtures. Fledgling's `tests/record.rs` builds fledgling store records; rewrite those assertions against this repo's record crate (`rookery-courses-record`, `CourseFile`), whose output is the `@rookery/courses` idea JSON (top-level `name`/`title`/`tags`/`data`).
2. Add `catalog_config()` to `courses/import/crates/nyu/`.
3. CLI: `catalog --school <id> --subject <slug> --out <dir>`: robots check first (refuse on Disallowed, print the rule), fetch the subject page, parse, and save each course through the record crate's `Store`; keep `lastmod.json` at `<out>/<school>/lastmod.json` as fledgling does.

## Non-goals

- No bulk scrape across subjects/terms (next bird).
- No network in `just check`.
- No changes to the Typst package.

## Verify

From the repo root:

```
nix develop "path:$PWD" -c bash -c 'cd courses/import && just check'
```

exits 0, and the ported catalog parse tests and the rewritten record test are among those run (`cargo test -p rookery-courses-catalog` inside the same shell prints `test result: ok` with a non-zero count).

Touches: courses/import/crates/catalog/, courses/import/crates/nyu/, courses/import/crates/cli/