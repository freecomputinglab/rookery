---
id: rookery-courses-importer-scaffold-071e6573
short-id: '071'
title: Courses importer scaffold
created-at: 2026-12-23T15:10:16+01:00
priority: 2
labels:
- feat-courses-import
deps: []
closed: true
closed-at: 2026-12-23T17:41:24+01:00
---
## Goal

Start the course importer: an unversioned Rust workspace at `courses/import/` inside the rookery repo that will scrape university registrars and write `@rookery/courses` JSON records. This bird lays the foundation: the toolchain in the flake, the workspace, the registrar domain model and trait ported from fledgling, a mock registrar, and a CLI skeleton that lists terms and searches the mock. Later birds add the record writer, real adapters, the catalog source and robots handling.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Source to port (read-only, never edit): `/home/lox/code/_other/fledgling` — a working Rust workspace whose `Cargo.toml`, `Justfile` and `crates/core/src/{lib,model,registrar,error,mock}.rs` are the starting point. Fledgling's conventions carry over: tests are offline (recorded fixtures under each crate's `tests/fixtures/`); network tests are `#[ignore]` and run via `just live`.

Why `courses/import/` and not `courses/0.1.0/import/`: package version dirs are copied whole by `just bump`, and a Rust workspace must not be duplicated per version. `scripts/versions.py` and `just check-versions` only look at `*/*/typst.toml`, so a dir without a `typst.toml` is ignored by them. The root `just build` DOES run `just` (the default recipe) in every dir with a Justfile (`find . -mindepth 2 -name Justfile`), so the default recipe must be cheap and must succeed.

## Steps

1. Root `flake.nix`: in `buildInputs = with pkgs; [` (`rg -nF 'buildInputs = with pkgs; [' flake.nix`, one hit) add `cargo`, `rustc`, `clippy`, `rustfmt`, `rust-analyzer`, and next to the `PLAYWRIGHT_*` env vars add `RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";` (copied from fledgling's `flake.nix`). Do not add a rust overlay.
2. `courses/import/Cargo.toml`: copy fledgling's root `Cargo.toml` (`[workspace] resolver = "3"`, `members = ["crates/*"]`, `[workspace.package]`, `[workspace.dependencies]`), keeping only dependencies used by crates in THIS bird (tokio, async-trait, thiserror, serde, serde_json, chrono, clap, anyhow); later birds add the rest. Add `courses/import/.gitignore` with `/target`.
3. `courses/import/crates/registrar/` (package name `rookery-courses-registrar`): port `crates/core/src/{lib,model,registrar,error,mock}.rs` from fledgling as-is, renaming the crate references (`fledgling_core` → `rookery_courses_registrar`). Keep: `SchoolId`, `School`, `Term`, `Query`, `CourseSummary`, `Meeting`, `CourseDetail`, `BulkAccess`, `trait Registrar` (`school`, `terms`, `search`, `details`, `bulk_access` defaulting to `Unknown`), `Registry`, `RegistrarError`/`Result`, `MockRegistrar` (with its `sample()` data). Port the unit tests in those files too.
4. `courses/import/crates/cli/` (package `rookery-courses-import`, `[[bin]] name = "rookery-courses-import"`): clap CLI with a global `--mock` flag (only registry for now: the mock) and subcommands `schools`, `terms --school <id>`, `search --school <id> --term <code> [--keyword K] [--subject S]`, printing one line per item (code, title, section for search). Use `tokio` main. Reuse fledgling's `crates/fledgling/src/{main,registry,cli}.rs` for structure only; drop every command not listed here.
5. `courses/import/Justfile`:

   ```
   default:
       @echo "rookery-courses-import: 'just check' to build and test"

   check:
       cargo fmt --all -- --check
       cargo clippy --workspace --all-targets -- -D warnings
       cargo test --workspace

   fmt:
       cargo fmt --all

   run *ARGS:
       cargo run -p rookery-courses-import -- {{ARGS}}

   # network tests against real registrars; never part of `check`
   live:
       cargo test --workspace -- --ignored
   ```
6. `courses/import/README.md`: what this is, the `just` recipes, the offline-tests rule, and that it writes records for `@rookery/courses` (`courses/<version>/schema/course.schema.json`).

## Non-goals

- No HTTP, no real registrar, no writing of records (later birds).
- No TUI.
- Do not add a `typst.toml` here, and do not touch `courses/0.1.0/` or any Typst package.
- No CI workflow changes.

## Verify

The devShell changed, so run through the flake (direnv will not have reloaded in a flight), from the repo root:

```
nix develop "path:$PWD" -c bash -c 'cd courses/import && just check'
nix develop "path:$PWD" -c bash -c 'cd courses/import && just run -- --mock search --school mock --term $(just run -- --mock terms --school mock | head -1 | cut -d" " -f1)'
just check-versions
```

The first and third exit 0; the second prints at least one course line. (If the mock's school id is not `mock`, use the id `just run -- --mock schools` prints.)

Touches: flake.nix, courses/import/