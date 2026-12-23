---
id: rookery-importer-robots-gated-scrape-b2e3f9ed
short-id: b2
title: Importer robots-gated scrape
created-at: 2026-12-23T15:10:16+01:00
priority: 1
labels:
- feat-courses-import
deps:
- blocked-by:rookery-importer-catalog-source-97750783
closed: true
closed-at: 2026-12-23T18:00:49+01:00
---
## Goal

Add bulk scraping to the course importer (`courses/import/`, Rust): walk every course of a school's term into `@rookery/courses` JSON records. It is gated by `robots.txt`, with an operator-written `robots-overrides.json` as the only way past an unclear or disallowing robots file. Ported from fledgling's `scrape` crate.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Preconditions: `courses/import/crates/{registrar,record,fose,nyu,catalog}` exist (`ls courses/import/crates`). If not, stop and report.

Source to port (read-only): `/home/lox/code/_other/fledgling/crates/scrape/` (`src/lib.rs`: `ScrapeOptions`, `ScrapeSummary`, `Depth`, `ScrapeError` incl. `RobotsDisallowed`, `OVERRIDES_FILE = "robots-overrides.json"`, `RobotsOverride { school, reason, decided_at }` camelCase, `load_overrides(root)` where a missing file = empty, `pub async fn scrape(..)`; `tests/scrape.rs`), and the `Scrape` command plus `summary_line` in `crates/fledgling/src/cli.rs` (`rg -n 'Command::Scrape' /home/lox/code/_other/fledgling/crates/fledgling/src/cli.rs`). Also read `/home/lox/code/_other/fledgling/docs/adding-a-school.md` section "Automated access and robots.txt".

Behaviour to keep: scrape refuses unless `bulk_access()` is `Allowed` OR an override for that school exists in `<out>/robots-overrides.json` (written by hand, never by the tool). Records go through the record crate's `Store::save` (merge, keeps owner fields). Sections missing from a fresh listing get `withdrawnAt` set, as fledgling does. The overrides file and `lastmod.json` are not course records: the walk that lists records must skip them (fledgling's `store.rs` skips non-record files at school level; keep that).

## Steps

1. `courses/import/crates/scrape/` (package `rookery-courses-scrape`): port src and tests, retargeted to `rookery-courses-record`.
2. CLI: `scrape --school <id> --term <code> --out <dir> [--depth listing|details]`, printing fledgling's summary line. On `RobotsDisallowed`, exit non-zero with the rule and a one-line hint that an override goes in `<out>/robots-overrides.json` (fields `school`, `reason`, `decidedAt`).
3. README in `courses/import/`: a "Scraping politely" section: robots first, overrides are a human decision, nothing pulls in bulk without one of the two.

## Non-goals

- No response cache, no subscriptions/pull from other feeds, no Atom output (feeds come from the Typst side).
- The tool never writes `robots-overrides.json`.
- No network in `just check`.

## Verify

From the repo root:

```
nix develop "path:$PWD" -c bash -c 'cd courses/import && just check'
nix develop "path:$PWD" -c bash -c 'cd courses/import && just run --mock scrape --school <mock-id> --term <code> --out /tmp/rc-scrape'
```

The first exits 0 with the ported scrape tests run. The second writes at least one JSON under `/tmp/rc-scrape/<mock-id>/<code>/` and prints the summary line (if the mock's `bulk_access` is `Unknown`, it instead refuses with the override hint; then write a `robots-overrides.json` for the mock school under `/tmp/rc-scrape` and re-run to see it succeed).

Touches: courses/import/crates/scrape/, courses/import/crates/cli/, courses/import/README.md, courses/import/Cargo.toml