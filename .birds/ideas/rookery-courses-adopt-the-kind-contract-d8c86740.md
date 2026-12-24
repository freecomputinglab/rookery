---
id: rookery-courses-adopt-the-kind-contract-d8c86740
short-id: d8c
title: Courses adopt the kind contract
created-at: 2026-12-24T09:52:21+01:00
priority: 3
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-core-idea-events-on-the-wire-7522a279
- blocked-by:rookery-core-idea-source-for-feeds-51983414
closed: true
closed-at: 2026-12-24T10:39:11+01:00
---
## Goal

Make `@rookery/courses` the first package to follow the kind contract. Its schema moves to the standard path `courses/0.1.0/schema.json` and declares the kind `course` (tag `course`). `#course` mints with `kind: COURSE-KIND`, and `course-filter(section)` becomes a predicate over an `ideas()` row, for core's `idea-source(kind: COURSE-KIND, where: course-filter(s))`. Unpacking course fields into tags is a separate bird; leave `data` as it is.

Paths are relative to the project root. `courses/0.1.0` has no release tag, so edit it in place. Read `CLAUDE.md` "Comment style" first. Precondition: the birds "Core idea events on the wire" and "Core idea source for feeds" have landed. Check that `rg -nF '#let idea-source(' core/0.2.1/src` and `rg -nF '#let kind(schema, name' core/0.2.1/src` each give one hit. If not, stop and report. `@rookery/core:0.2.1` must resolve to this checkout: run `ls -la ~/.cache/typst/packages/rookery/core/`, and if `0.2.1` is not a symlink into this repository, run `just link-cache` at the root.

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

## Facts (anchors run at filing)

- Today's schema is `courses/0.1.0/schema/course.schema.json`. Its keys are `$schema`, `$id` (`.../courses/0.1.0/schema/course.schema.json`), `title`, `allOf` and `$defs`. `allOf` is `[{"$ref": <core schema $id>}, {"properties": {"data": {"$ref": "#/$defs/course"}}, "required": ["data"]}]`, and `$defs` holds `datetime`, `date`, `meeting`, `reading`, `week`, `assignment` and `course`. Here `$defs/course` is the REGISTRAR RECORD (the shape of `data`), not the kind, so it must be renamed.
- A course file already carries its tags: `courses/0.1.0/test/fixtures/sample.json` has `"tags": {"course": null, "school-nyu": null, "term-1268": null}`. `#course` also adds `course`, `school-<school>` and `term-<termCode>` when absent: `rg -nF 'let added = (course: none' courses/0.1.0/src`, in `src/course.typ`.
- `#let course(record, body: auto, ..args)` (`src/course.typ`, around line 11) mints with `idea-from-json((..record, tags: tags), body: rendered, ..args)`. `idea-from-json` forwards named `..args` to core's `idea`, so a `kind:` argument passes straight through.
- `src/course.typ` imports `@rookery/core:0.2.1` (`rg -nF '#import "@rookery/core:0.2.1": idea-from-json' courses/0.1.0/src`). `src/lib.typ` re-exports `course, course-updated`, `course-sections, course-filter` and `courses-table`.
- `#let course-filter(section) = it => {` (`src/sections.typ`, around line 43) reads `it.at("categories", default: ())`, requires `section.school-tag`, then requires `section.tag` when it is not `none`, else no `term-*` tag at all. Its callers: `test/sections.typ` (lines 47-53, beacon-shaped `(categories: (..))` dictionaries), the readme section "Advertising sections as Atom feeds" (`rg -nF 'items(filter: course-filter(s))' courses/0.1.0/readme.md`), and `example/content/_lib/rookery.typ`, which only re-exports it.
- An `ideas(values: true)` row carries `tags` (an array of tag NAMES) and `kinds` (kind ids).
- Every mention of the old path or `$id` (list them with `rg -n 'course\.schema\.json' -g '!.birds' -g '!target' -g '!build' .`). At filing they are: `courses/0.1.0/test/fixtures/sample.json` and `example/content/courses/*.json` (`$schema`), `courses/0.1.0/test/validate.py` (comment), `courses/0.1.0/readme.md`, `courses/0.1.0/Justfile` (`validate-schema`), `courses/import/README.md`, `courses/import/crates/record/src/file.rs` (`pub const SCHEMA_URI`, written as each built file's `$schema`), `courses/import/crates/record/src/lib.rs` (doc comment) and `courses/import/crates/record/tests/record.rs` (`read_json("courses/0.1.0/schema/course.schema.json")`).

## Steps

1. Move `courses/0.1.0/schema/course.schema.json` to `courses/0.1.0/schema.json` and remove the empty `schema/` directory. In it:
   - Set `$id` to `https://tangled.org/fcl.ohrg.org/rookery/courses/0.1.0/schema.json`.
   - Rename `$defs/course` to `$defs/record`, and update every `"#/$defs/course"` reference inside the file to `"#/$defs/record"`.
   - Add a new `$defs/course`, which constrains only the course's own tags and its `data` and does NOT reference core: `{"properties": {"data": {"$ref": "#/$defs/record"}, "tags": {"properties": {"course": {"type": "null"}}, "patternProperties": {"^school-": {"type": "null"}, "^term-": {"type": "null"}}, "required": ["course"]}}, "required": ["data"]}`.
   - Keep a top-level `allOf`, now `[{"$ref": "https://tangled.org/fcl.ohrg.org/rookery/core/0.2.1/schema.json"}, {"$ref": "#/$defs/course"}]`, so validating a file against this schema alone still means "a core idea that is a course".
   - Add `"x-rookery": {"kinds": {"course": {"tag": "course"}}}`. Leave out `standard`; the courses standard waits for `@rookery/events` (birds labelled `feat-events`; its converter will be `course-to-jscalendar`).
2. Set every `$schema` in a course file, and the importer's `SCHEMA_URI`, to `https://tangled.org/fcl.ohrg.org/rookery/courses/0.1.0/schema.json` (the whole file: core plus course). Also add `"kinds": ["https://tangled.org/fcl.ohrg.org/rookery/courses/0.1.0/schema.json#/$defs/course"]` to every course file (`sample.json` and the two `example/content/courses/*.json`), and make the importer write that same `kinds` array: find where `courses/import/crates/record/src/file.rs` writes `SCHEMA_URI` into a file, and add the field there from a second constant, `KIND_URI`. Update the remaining path mentions from the Facts list to `courses/0.1.0/schema.json`.
3. Create `courses/0.1.0/src/kind.typ`: import `kind` from `@rookery/core:0.2.1`, then `#let _SCHEMA = json("../schema.json")` and `#let COURSE-KIND = kind(_SCHEMA, "course")`. Re-export `COURSE-KIND` from `src/lib.typ`.
4. In `#course`, pass `kind: COURSE-KIND` to `idea-from-json(..)`. `#course` rebinds `let args = args.named()` near its top, so `args` is a dictionary there. A caller-supplied `kind:` would clash: assert `"kind" not in args`, with a message naming `@rookery/courses: course`.
5. Make `course-filter(section)` a predicate over an `ideas()` row: same logic, reading `row.at("tags", default: ())` instead of `categories`, and also requiring `COURSE-KIND.id in row.at("kinds", default: ())`. Rewrite the readme recipe as `#context configure(feeds: course-sections().map(s => feed(path: s.path, title: s.title, base-url: "https://example.org", sources: (idea-source(kind: COURSE-KIND, where: course-filter(s), updated: course-updated),))))`, importing `idea-source` from `@rookery/core:0.2.1`, and drop its sentence about `syndicate: (updated: course-updated)`: the source takes `updated:` itself.
6. Tests: in `courses/0.1.0/test/units.typ`, assert that a minted course's `ideas(values: true)` row has `kinds == (COURSE-KIND.id,)`. In `test/sections.typ`, rewrite lines 47-53 over row-shaped dictionaries `(tags: (..), kinds: (COURSE-KIND.id,))` with the same expectations, and add that `course-filter(fall)` rejects `(tags: ("course", "school-nyu", "term-1268"), kinds: ())`.

## Non-goals

- Do not move any `data` field into tags (another bird, "Courses unpack record into tags").
- Do not change the registrar record's own shape (`$defs/record`) or the importer's output beyond the `$schema` string.
- Do not add a `standard` converter.

## Touches

Touches: courses/0.1.0/schema.json, courses/0.1.0/schema/course.schema.json, courses/0.1.0/src/kind.typ, courses/0.1.0/src/lib.typ, courses/0.1.0/src/course.typ, courses/0.1.0/src/sections.typ, courses/0.1.0/test/units.typ, courses/0.1.0/test/sections.typ, courses/0.1.0/test/fixtures/sample.json, courses/0.1.0/test/validate.py, courses/0.1.0/Justfile, courses/0.1.0/readme.md, courses/import/README.md, courses/import/crates/record/src/file.rs, courses/import/crates/record/src/lib.rs, courses/import/crates/record/tests/record.rs, example/content/courses/econ-2-001.json, example/content/courses/hist-ua-10-001.json

## Verify

1. `cd courses/0.1.0 && just test` succeeds.
2. `cd courses/0.1.0 && just validate-schema` succeeds, using `../../core/0.2.1/schema.json` and `schema.json` as its two schema arguments.
3. `cd courses/import && cargo test -p rookery-courses-record` passes.
4. `rg -n 'course\.schema\.json' -g '!.birds' -g '!target' -g '!build' .` prints nothing.