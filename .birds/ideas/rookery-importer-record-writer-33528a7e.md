---
id: rookery-importer-record-writer-33528a7e
short-id: '335'
title: Importer record writer
created-at: 2026-12-23T15:10:16+01:00
priority: 2
labels:
- feat-courses-import
deps:
- blocked-by:rookery-courses-importer-scaffold-071e6573
- blocked-by:rookery-courses-package-9a19289a
- blocked-by:rookery-idea-schema-admits-schema-key-128ed61d
closed: true
closed-at: 2026-12-23T17:52:30+01:00
---
## Goal

Make the course importer (`courses/import/`, Rust) write course records as `@rookery/courses` JSON files: one idea-shaped JSON file per course section, valid against `courses/0.1.0/schema/course.schema.json`. A refresh updates the registrar-owned fields and keeps the owner's own fields (weeks, assignments).

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Preconditions (stop and report if false): `courses/import/crates/registrar/` exists with `CourseDetail` (`rg -nF 'pub struct CourseDetail' courses/import/crates`), and `courses/0.1.0/schema/course.schema.json` plus `core/0.2.1/schema/idea.schema.json` exist.

Source to port (read-only): `/home/lox/code/_other/fledgling/crates/store/src/record.rs` (`CourseRecord`, `Meeting`, `Weekday`, `Week`, `Reading`, `Assignment`, `CourseRecord::from_detail`) and `crates/store/src/store.rs` (`slug`, `term_dir_name`, `slugify`, `save` merge semantics, atomic `write`). Read `courses/0.1.0/readme.md` and the course schema for the target shape: a top-level idea (`name`, `title`, `tags`, `created`, `data`), with the fledgling record under `data` in camelCase, WITHOUT fledgling's `id` and `source` fields.

## Steps

1. New crate `courses/import/crates/record/` (package `rookery-courses-record`): serde types `CourseFile { schema: String (serde rename "$schema"), name, title, tags: BTreeMap<String, Option<serde_json::Value>>, created: Option<String>, data: CourseRecord }` and `CourseRecord` etc. ported from fledgling, minus `id` and `source`. `deny_unknown_fields` on both, as fledgling has.
2. `CourseFile::from_detail(detail, now)`: `name` = slug `<school>-<termCode>-<courseCode>-<section>` lowercased with fledgling's `slugify`; `title` = `"<courseCode> <name>"`; tags `course`, `school-<school>`, `term-<termCode>` (each `null`); `created` = `now` as RFC 3339 `Z`; `data` = fledgling's `from_detail` mapping (chrono times → `"HH:MM"`).
3. `Store { root }` with `path_for(file)` = `<root>/<school>/<termCode or "_uncategorized">/<slug>.json`, `load`, and `save(new)` that merges with an existing file exactly as fledgling's `Store::save` does: registrar-owned fields replaced, `weeks`/`assignments` kept from disk, `created` kept from disk, `updatedAt` set only when registrar content changed, `withdrawnAt` cleared on re-save. Atomic write (temp file + rename). Never write a `.typ` file.
4. Validation test: add `jsonschema` (version from fledgling's workspace deps) as a dev-dependency. Load `../../../0.1.0/schema/course.schema.json` and `../../../../core/0.2.1/schema/idea.schema.json` (paths relative to the crate dir; derive them from `env!("CARGO_MANIFEST_DIR")`), register the core schema under its `$id` so the `$ref` resolves offline (jsonschema's `options().with_resource(..)`; check the crate's docs for the exact 0.30 API with `cargo doc` or the source in `~/.cargo/registry`), and assert that a record built from `MockRegistrar::sample()` data validates.
5. Port fledgling's store merge tests (from `crates/store/src/store.rs` / `tests/`) that apply to these fields.
6. CLI: add `save --school <id> --term <code> --key <registrarKey> --out <dir>` to `rookery-courses-import` (fetch details from the registry, `Store::save`) and print the written path. Works with `--mock`.

## Non-goals

- No real registrar adapters, no robots handling, no bulk scrape.
- Do not change the Typst package or its schema; if the schema and fledgling's record disagree, follow the schema and say so in the report.
- No CSL `library.json` handling.

## Verify

From the repo root:

```
nix develop "path:$PWD" -c bash -c 'cd courses/import && just check'
nix develop "path:$PWD" -c bash -c 'cd courses/import && just run --mock save --school <mock-id> --term <code> --key <key> --out /tmp/rc-out'
```

The first exits 0 (including the schema validation test). The second prints a path under `/tmp/rc-out/<mock-id>/<code>/` whose JSON has `data.school` set (pick ids with `just run --mock schools/terms/search`). Running it twice leaves `created` unchanged.

Touches: courses/import/Cargo.toml, courses/import/crates/record/, courses/import/crates/cli/