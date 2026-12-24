---
id: rookery-courses-unpack-record-into-tags-09100a4a
short-id: '091'
title: Courses keep their scalar facts in tags
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-validate-every-schema-json-98c34a13
- blocked-by:rookery-courses-adopt-the-kind-contract-d8c86740
closed: true
closed-at: 2026-12-24T10:48:09+01:00
---
## Goal

A course's scalar facts live in `course-*` TAGS, and only there. The registrar record in `data` keeps the nested material (`meetings`, `weeks`, `assignments`, `registrarExtra`) plus prose and bookkeeping (`name`, `description`, `schemaVersion`, `fetchedAt`, `detailsFetchedAt`, `updatedAt`). Decided over "copy into tags and keep in data" and "read data directly": tags are rookery's metadata primitive, and nothing is stored twice. The importer writes the new shape, upgrades an old file when it reads one, and `#course`, the catalog views and the schema all read tags.

Paths are relative to the project root. `courses/0.1.0` has no release tag, so edit it in place. Read `CLAUDE.md` "Comment style" first. Precondition: the birds "Courses adopt the kind contract" and "Validate every schema.json" have landed: `courses/0.1.0/schema.json` exists with `$defs/record` and `$defs/course`, and `rg -nF 'validate-schemas' Justfile` hits. If not, stop and report.

## The kind contract (shared by every bird labelled `feat-idea-kinds`)

This is the design the whole batch implements. It is restated in every bird so each stands alone. The aim is that every rookery idea serializes to ONE JSON shape. Kinds of idea compose on a single note (a cfp is also a todo; a course will also be an event), and a consumer such as the planned rookery TUI or the static JSON API reads every idea the same way, using the kinds it knows and ignoring the ones it does not.

- **One schema per package, at a fixed path.** Every package that defines a kind of note, or a tag other packages reuse, ships `<pkg>/<version>/schema.json` (JSON Schema draft 2020-12) next to its `typst.toml`. Its `$id` is exactly `https://tangled.org/fcl.ohrg.org/rookery/<pkg>/<version>/schema.json`. `just bump` already rewrites `<pkg>/<old>` path strings in a copied directory, so `$id`s and `$ref`s follow a version bump.
- **Core's `schema.json` is THE idea shape**: `name`, `title`, `tags`, `created`, `from`, `descends`, `href`, `body`, `data`, `kinds` (an array of kind URIs, default `[]`), and an optional `$schema` string. Every serialized idea, of any kind or of several, validates against it.
- **A kind is a `$defs` entry that constrains TAGS only.** A package's kinds live at `$defs/<kind-name>` and are listed in a top-level `"x-rookery": {"kinds": {"<kind-name>": {"tag": "<tag>", "standard": {"name": "...", "uri": "..."}}}}` (`standard` is optional). A kind def has the shape `{"properties": {"tags": {"properties": {...}, "patternProperties": {...}, "required": ["<tag>"]}}}`, plus `"properties": {"data": ...}` only if the kind owns `data`. It does NOT `$ref` core. Composition is `allOf` over core plus each of the idea's kinds, so two kinds on one idea never fight over a top-level `additionalProperties`. JSON Schema 2020-12 ignores unknown keywords, so `x-rookery` is legal.
- **Tags are the metadata primitive, namespaced per kind** (`todo-*`, `cfp-*`, `course-*`, `citation-*`, `event`, `timeline-log`), so kinds compose without colliding. `data` stays only for nested payload that cannot reasonably be a tag; at most one kind on an idea may own `data`.
- **Loading a schema.** A Typst package can only read files inside itself, so each package loads its own: `src/kind.typ` holds `#let _SCHEMA = json("../schema.json")` and `#let <NAME>-KIND = kind(_SCHEMA, "<kind-name>")`, using core's `kind`. The constant is exported from the package's `lib.typ`, and the package's constructor passes it to core's `idea(kind: ..)`.
- **`kind(schema, name, standard: none)`** (core) returns `(id: schema.at("$id") + "#/$defs/" + name, tag: <the declared tag>, standard: standard)`. `standard` is `none` or a function `row => dictionary`, the converter to the kind's open standard.
- **`#idea(kind: none)`** (core) takes a kind or an array of kinds. It asserts that the merged tags contain each kind's tag, then records `kinds: (<ids>)` (always an array, possibly empty) on the registry record and on every `ideas()` row.
- **The wire** (core). `idea-event(row)` is `idea-to-json(row)` plus `"$schema": <core's $id>` and `"kinds": row.kinds`. `events(kind: none, format: "rookery", ..)` returns a plain array of those, optionally only ideas having `kind`; with `format: "standard"` it returns that kind's `standard` converter output instead. `jscal-local(dt)` and `jscal-utc(dt)` (core) format datetimes the way JSCalendar wants them, for every converter.
- **Feeds** (core). `idea-source(kind: none, tagged: none, where: none, updated: none, calendar: false)` returns a `@rheo/feeds` source (`cfg => entries`) built on `ideas()`, so a project advertises one feed per kind with `sources: (idea-source(kind: TODO-KIND),)`. Core never imports feeds; the source is only the shape feeds calls. With `calendar: true` each entry also carries the kind's `standard` output as `calendar`, which `@rheo/feeds`'s `format: "ics"` writes as iCalendar text. The `<feeds:item>` beacon is not part of the contract.
- **Open standards where one exists.** A kind maps to an existing open standard through its `standard` converter, never by renaming its tags; the tags stay the rookery-native, filterable form. The standards chosen are: todo (and so cfp) to JSCalendar `Task` (RFC 8984, the JSON form of iCalendar VTODO); event to JSCalendar `Event` (meetings are events: `@rookery/events` absorbs `@rookery/meetings`); citation to CSL-JSON; course to a JSCalendar `Group`. Events and courses are the birds labelled `feat-events`. Rookery-only facts in a JSCalendar object go under the vendor prefix `fcl.ohrg.org:<name>`, as RFC 8984 §3.3 names an extension.

## The move (decided)

| tag | value | was `data.` |
| --- | --- | --- |
| `course-school` | string (required) | `school` |
| `course-term` | string | `termCode` |
| `course-term-label` | string | `termLabel` |
| `course-code` | string | `courseCode` |
| `course-section` | string | `section` |
| `course-instructors` | array of strings (omitted when empty) | `instructors` |
| `course-url` | string | `url` |
| `course-registrar-key` | string | `registrarKey` |
| `course-withdrawn` | date-time string (present only when withdrawn) | `withdrawnAt` |

The presence tags `course`, `school-<school>` and `term-<termCode>` stay: feeds and search pills filter on them. `CourseRecord::SCHEMA_VERSION` goes from 1 to 2.

## Facts (anchors run at filing)

Rust, all under `courses/import/crates/`:
- `record/src/file.rs`: `pub const SCHEMA_URI` (~line 12), `SCHEMA_VERSION: u32 = 1` (~16). `pub struct CourseFile` (~19, `deny_unknown_fields`): `$schema`, `name`, `title`, `tags: BTreeMap<String, Option<serde_json::Value>>`, `created`, `data: CourseRecord`. `pub struct CourseRecord` (~32, camelCase, `deny_unknown_fields`) holds, in order: `schema_version, school, term_code, term_label, registrar_key, course_code, name, section, instructors, description, url, fetched_at, details_fetched_at, withdrawn_at, updated_at, meetings, registrar_extra, weeks, assignments`.
- `from_summary` (~158) writes the presence tags (`"course"`, `school-…`, `term-…`, each `None`) and the scalars; `from_detail` (~202) adds description, url, meetings, registrar_extra; `merge_from_registrar` (~228) copies fresh registrar fields over an existing file and keeps `created`, `weeks`, `assignments`, `updated_at`; `content()` (~272) is the change test.
- `catalog/src/lib.rs` (~44-72) builds the same tag list and record separately.
- `record/src/store.rs`: `path_for` (~39) builds `<root>/<school>/<term>/<slug>.json` from the record's school and term; `resolve` (~95) compares `registrar_key`; `save` (~126) merges and moves `updated_at`.
- `scrape/src/lib.rs` withdrawal loop (`// 2. Withdrawals.`, ~257-276) sets `file.data.withdrawn_at`; `existing_records` (~332) reads keys.
- `CourseSummary` in `registrar/src/model.rs` is the REGISTRAR model and keeps its fields; only the stored record changes.
- Tests: `record/tests/record.rs` (9 tests, including `built_files_validate_against_the_course_schema`, `resave_keeps_owner_fields_and_created`, `colliding_sections_get_separate_files`), `scrape/tests/scrape.rs` (14 tests), `catalog/tests/record.rs`. `cd courses/import && just check` runs fmt, clippy `-D warnings`, and `cargo test --workspace`.

Typst, under `courses/0.1.0/src/`:
- `course.typ` (~18-27): asserts `data.school`, builds `let added = (course: none, "school-" + data.school: none)` and the `term-` tag from `data.termCode`; `course-updated` (~41) reads `data.updatedAt` (stays in data).
- `sections.typ` (~12-29): reads `school`, `termCode`, `termLabel` from data.
- `table.typ`: `withdrawnAt` (~25), `section` (~31), `instructors` (~32), `school`/`termCode` (~52); `meetings` (~33) stays in data.
- `view.typ` `get(k)` (~57) reads `courseCode`, `section`, `termLabel`, `withdrawnAt`, `instructors`, `url` (move) and `meetings`, `description`, `registrarExtra`, `weeks`, `assignments` (stay).
- Course JSON files: `courses/0.1.0/test/fixtures/sample.json`, `example/content/courses/econ-2-001.json`, `example/content/courses/hist-ua-10-001.json`.

## Steps

1. Rust record. Remove the nine moved fields from `CourseRecord`'s serialized form. Keep reading version-1 files: hold the old fields in a private `#[serde(default, skip_serializing)]` legacy struct (flattened) or equivalent, and add `CourseFile::upgrade(&mut self)` that moves any legacy values into the tags of the table (without overwriting a tag already present), then sets `schema_version = 2`. Call `upgrade` wherever a file is read from disk (`resolve`'s occupant, `existing_records`, `school_files`, the CLI), so every write is version 2.
2. Add accessors on `CourseFile` reading the tags: `school()`, `term_code()`, `term_label()`, `course_code()`, `section()`, `registrar_key()`, `withdrawn_at()`, and setters where the importer writes them (`set_withdrawn_at(Option<DateTime<Utc>>)`, which adds or removes `course-withdrawn`). Port `from_summary`, `from_detail`, `merge_from_registrar`, `catalog`'s builder, `store.rs` and `scrape` to them. Let the compiler find every site.
3. Schema `courses/0.1.0/schema.json`: drop the nine properties from `$defs/record`, change its `schemaVersion` to allow 2, and give `$defs/course`'s `tags.properties` the nine tags with the table's types, `course-school` added to `required`.
4. Migrate the three course JSON files to version 2 by hand (move the values into tags per the table, delete them from `data`, set `schemaVersion: 2`).
5. Typst: in `course.typ`, assert and read `course-school`/`course-term` from `record.tags` instead of `data` (the presence tags are still derived from them); in `sections.typ`, `table.typ` and `view.typ`, read the moved facts from the row's `tags-dict` (or the record's `tags`), and keep reading the nested ones from `data`.
6. Tests. Rust: a version-1 file (write one inline in the test, with every legacy field) upgrades to version 2 with each value in its tag and none left in `data`; a resave writes version 2; `built_files_validate_against_the_course_schema` keeps passing against the new schema; the withdrawal tests in `scrape.rs` now check `course-withdrawn`. Typst: `courses/0.1.0/test/units.typ` asserts a minted course's `tags-dict` carries `course-code` and its `data` has no `courseCode`; `test/sections.typ` and `test/view.typ` pass with their expectations unchanged.
7. `courses/0.1.0/readme.md` and `courses/import/README.md`: the table above, replacing any description of these fields as `data` keys.

## Non-goals

- No change to `CourseSummary` or any registrar crate's parsing.
- Do not change the store's paths or file names (the identity fix is the bird "Importer finds a course by registrar key").
- Do not move `name`, `description`, `updatedAt`, `fetchedAt`, `detailsFetchedAt` or any nested field.

## Touches

Touches: courses/import/crates/record/src/file.rs, courses/import/crates/record/src/store.rs, courses/import/crates/record/tests/record.rs, courses/import/crates/catalog/src/lib.rs, courses/import/crates/catalog/tests/record.rs, courses/import/crates/scrape/src/lib.rs, courses/import/crates/scrape/tests/scrape.rs, courses/import/crates/cli/src/cli.rs, courses/import/README.md, courses/0.1.0/schema.json, courses/0.1.0/src/course.typ, courses/0.1.0/src/sections.typ, courses/0.1.0/src/table.typ, courses/0.1.0/src/view.typ, courses/0.1.0/test/units.typ, courses/0.1.0/test/fixtures/sample.json, courses/0.1.0/readme.md, example/content/courses/econ-2-001.json, example/content/courses/hist-ua-10-001.json

## Verify

1. `cd courses/import && just check` passes.
2. `cd courses/0.1.0 && just test` passes.
3. `just validate-schemas` at the root exits 0.
4. `rg -n '"courseCode"|"registrarKey"|"termCode"' courses/0.1.0/test/fixtures example/content/courses` prints nothing.
5. `cd example && just build` exits 0.
