---
id: rookery-core-kinds-and-schema-json-6718f829
short-id: '6718'
title: Core kinds and schema.json
created-at: 2026-12-24T09:52:21+01:00
priority: 4
labels:
- feat-idea-kinds
deps: []
closed: true
closed-at: 2026-12-24T10:34:29+01:00
---
## Goal

Give rookery a standard per-package `schema.json`, and let a note declare which kind it is. Core's schema moves to `core/0.2.1/schema.json`. Core gains `kind(schema, name, standard: none)` and a `kind:` parameter on `#idea` (one kind or several), and `ideas()` rows carry a `kinds` array. This bird does NOT touch serialization output or feeds; a later bird in the batch, "Core idea events on the wire", does that.

Repo root is the project root; all paths below are relative to it. `core/0.2.1` has no release tag, so edit it in place (no version bump). Read `CLAUDE.md` "Comment style" before writing any comment.

## The kind contract (shared by every bird labelled `feat-idea-kinds`)

This is the design the whole batch implements. It is restated in every bird so each stands alone. The aim is that every rookery idea serializes to ONE JSON shape. Kinds of idea compose on a single note (a cfp is also a todo; a course will also be an event), and a consumer such as the planned rookery TUI or the static JSON API reads every idea the same way, using the kinds it knows and ignoring the ones it does not.

- **One schema per package, at a fixed path.** Every package that defines a kind of note, or a tag other packages reuse, ships `<pkg>/<version>/schema.json` (JSON Schema draft 2020-12) next to its `typst.toml`. Its `$id` is exactly `https://tangled.org/fcl.ohrg.org/rookery/<pkg>/<version>/schema.json`. `just bump` already rewrites `<pkg>/<old>` path strings in a copied directory, so `$id`s and `$ref`s follow a version bump.
- **Core's `schema.json` is THE idea shape**: `name`, `title`, `tags`, `created`, `from`, `descends`, `href`, `body`, `data`, `kinds` (an array of kind URIs, default `[]`), and an optional `$schema` string. Every serialized idea, of any kind or of several, validates against it.
- **A kind is a `$defs` entry that constrains TAGS only.** A package's kinds live at `$defs/<kind-name>` and are listed in a top-level `"x-rookery": {"kinds": {"<kind-name>": {"tag": "<tag>", "standard": {"name": "...", "uri": "..."}}}}` (`standard` is optional). A kind def has the shape `{"properties": {"tags": {"properties": {...}, "patternProperties": {...}, "required": ["<tag>"]}}}`, plus `"properties": {"data": ...}` only if the kind owns `data`. It does NOT `$ref` core. Composition is `allOf` over core plus each of the idea's kinds, so two kinds on one idea never fight over a top-level `additionalProperties`. JSON Schema 2020-12 ignores unknown keywords, so `x-rookery` is legal.
- **Tags are the metadata primitive, namespaced per kind** (`todo-*`, `cfp-*`, `course-*`, `citation-*`, `event`, `timeline-log`), so kinds compose without colliding. `data` stays only for nested payload that cannot reasonably be a tag; at most one kind on an idea may own `data`.
- **Loading a schema.** A Typst package can only read files inside itself, so each package loads its own: `src/kind.typ` holds `#let _SCHEMA = json("../schema.json")` and `#let <NAME>-KIND = kind(_SCHEMA, "<kind-name>")`, using core's `kind`. The constant is exported from the package's `lib.typ`, and the package's constructor passes it to core's `idea(kind: ..)`.
- **`kind(schema, name, standard: none)`** (core) returns `(id: schema.at("$id") + "#/$defs/" + name, tag: <the declared tag>, standard: standard)`. `standard` is `none` or a function `row => dictionary`, the converter to the kind's open standard.
- **`#idea(kind: none)`** (core) takes a kind or an array of kinds. It asserts that the merged tags contain each kind's tag, then records `kinds: (<ids>)` (always an array, possibly empty) on the registry record and on every `ideas()` row.
- **The wire** (core). `idea-event(row)` is `idea-to-json(row)` plus `"$schema": <core's $id>` and `"kinds": row.kinds`. `events(kind: none, as: "rookery", ..)` returns a plain array of those, optionally only ideas having `kind`; with `as: "standard"` it returns that kind's `standard` converter output instead. `jscal-local(dt)` and `jscal-utc(dt)` (core) format datetimes the way JSCalendar wants them, for every converter.
- **Feeds** (core). `idea-source(kind: none, tagged: none, where: none, updated: none, calendar: false)` returns a `@rheo/feeds` source (`cfg => entries`) built on `ideas()`, so a project advertises one feed per kind with `sources: (idea-source(kind: TODO-KIND),)`. Core never imports feeds; the source is only the shape feeds calls. With `calendar: true` each entry also carries the kind's `standard` output as `calendar`, which `@rheo/feeds`'s `format: "ics"` writes as iCalendar text. The `<feeds:item>` beacon is not part of the contract.
- **Open standards where one exists.** A kind maps to an existing open standard through its `standard` converter, never by renaming its tags; the tags stay the rookery-native, filterable form. The standards chosen are: todo (and so cfp) to JSCalendar `Task` (RFC 8984, the JSON form of iCalendar VTODO); event to JSCalendar `Event` (meetings are events: `@rookery/events` absorbs `@rookery/meetings`); citation to CSL-JSON; course to a JSCalendar `Group`. Events and courses are the birds labelled `feat-events`. Rookery-only facts in a JSCalendar object go under the vendor prefix `fcl.ohrg.org:<name>`, as RFC 8984 §3.3 names an extension.

## Facts (all anchors run at filing; one hit each unless noted)

- `#idea`'s signature: `rg -nF 'descends: (), data: none,' core/0.2.1/src`, in `core/0.2.1/src/idea.typ` around line 72 (`#let idea(`).
- `data` is validated there: `rg -nF 'data == none or type(data) == dictionary' core/0.2.1/src` (around line 116).
- Tags are merged into their final form at `rg -nF 'let tags = _merge-base-tags(tag, _merge-base-tags(base-tags, tags))' core/0.2.1/src` (around line 150). Assert the kind tag AFTER this line.
- The registry record `let rec = (` stores `data: data,` (`rg -nF 'data: data,' core/0.2.1/src/idea.typ`, around line 511).
- `ideas()` rows are built in `core/0.2.1/src/data.typ`: `rg -nF 'data: rec.at("data", default: none),' core/0.2.1/src/data.typ` (around line 425). The reserved row fields are `#let _ROW-FIELDS = (` (around line 38); its comment says these are names a projection may not shadow.
- `core/0.2.1/src/state.typ` has a second `data: rec.at("data", default: none),` (around line 201, inside `_syndicate-updated`); leave it alone.
- `core/0.2.1/src/lib.typ` re-exports modules with lines like `#import "serial.typ": *` (around line 53).
- Core's schema is today `core/0.2.1/schema/idea.schema.json` with `"$id": "https://tangled.org/fcl.ohrg.org/rookery/core/0.2.1/schema/idea.schema.json"`.
- Every other mention of that path (run `rg -n 'idea\.schema\.json' -g '!.birds' -g '!target' -g '!build' .` to list them; at filing: `courses/0.1.0/schema/course.schema.json` (`$ref`), `courses/0.1.0/Justfile` (`validate-schema`), `courses/0.1.0/readme.md`, `courses/import/crates/record/tests/record.rs` (`read_json("core/0.2.1/schema/idea.schema.json")`), `core/0.2.1/readme.md` (two lines), `core/0.2.1/src/serial.typ` (two comments)).
- Tests: `core/0.2.1/test/units.typ` (run by `cd core/0.2.1 && just test`, which uses native `typst compile --features html --root .`). Panic cases go in `core/0.2.1/test/panics.sh`, one line per case in the form `expect_panic test/panic-<name>.typ "<message substring>"`, with one fixture file per case.

## Steps

1. Move `core/0.2.1/schema/idea.schema.json` to `core/0.2.1/schema.json` and remove the now-empty `core/0.2.1/schema/` directory. Set its `$id` to `https://tangled.org/fcl.ohrg.org/rookery/core/0.2.1/schema.json`, and add to `properties`: `"kinds": {"type": "array", "items": {"type": "string"}, "default": [], "description": "Kind URIs (`<package schema $id>#/$defs/<kind>`) this idea conforms to."}`. Change nothing else in it.
2. Update every hit of the `rg` in the Facts above to the new path or `$id`, EXCEPT anything under `.birds/`.
3. Create `core/0.2.1/src/kind.typ` with a header comment and:
   - `#let IDEA-SCHEMA-ID = json("../schema.json").at("$id")`.
   - `#let kind(schema, name, standard: none)`. Assert, each with a message starting `@rookery/core: kind`: `schema` is a dictionary with a string `$id`; `schema.at("x-rookery", default: (:)).at("kinds", default: (:))` contains `name`, whose value has a string `tag`; `schema.at("$defs", default: (:))` contains `name`; `standard` is `none` or a function. Return `(id: schema.at("$id") + "#/$defs/" + name, tag: <the tag>, standard: standard)`.
   - It must import nothing from `idea.typ`, `data.typ` or `serial.typ`; a later bird imports `kind.typ` from `serial.typ`.
4. In `core/0.2.1/src/lib.typ`, add `#import "kind.typ": *` beside `#import "serial.typ": *`.
5. In `#let idea(`, add the named parameter `kind: none` right after `data: none`. Before using it, run `rg -n '\bkind\b' core/0.2.1/src/idea.typ`: at filing the only hits are comments and `figure(kind: ..)` calls, which are named arguments and do not clash. Next to the `data` assert, normalize: `let kinds = if kind == none { () } else if type(kind) == array { kind } else { (kind,) }`. Assert that each element is a dictionary with string `id` and `tag`, with a message naming `@rookery/core` and `kind`, and saying a kind comes from `kind(json("../schema.json"), "<name>")`. After the merged `let tags = ...` line, assert `k.tag in tags` for every `k` in `kinds`, with a message naming the missing tag and that kind's id. Drop duplicate ids, keeping the first.
6. In `let rec = (`, add `kinds: kinds.map(k => k.id),` next to `data: data,`.
7. In `data.typ`, add `kinds: rec.at("kinds", default: ()),` next to the row's `data:` line, and `"kinds"` to `_ROW-FIELDS`.
8. Tests in `core/0.2.1/test/units.typ`: build a schema dictionary inline (`$id`, `$defs: (thing: (:))`, `x-rookery: (kinds: (thing: (tag: "thing")))`). Assert that `kind(..)` returns the expected `id` and `tag`; that an `#idea` minted with `kind:` and the tag `thing` yields a row whose `kinds` equals `(that id,)`; that `kind: (K1, K2)` with both tags yields both ids in order; and that an idea without `kind:` has `kinds == ()`. Add panic cases: `kind:` without its tag (`test/panic-kind-tag.typ`, substring of your message), and `kind(..)` given a name missing from `x-rookery.kinds` (`test/panic-kind-name.typ`).
9. Document it in `core/0.2.1/readme.md`, under `## Serialization` (`rg -nF '## Serialization' core/0.2.1/readme.md`): a short subsection on `kind`, the `schema.json` convention, `#idea(kind:)` taking one kind or several, and why kinds compose (each constrains only its own namespaced tags), with one example of a package's `src/kind.typ`.
10. In the root `CLAUDE.md`, add a section `## Kinds: one schema.json per package` directly above `## Cross-package data without an import` (`rg -nF 'Cross-package data without an import' CLAUDE.md`). Summarize the kind contract above in at most 15 lines: one JSON shape for every idea, the path and `$id` rule, `$defs/<kind>` constraining tags only plus `x-rookery.kinds`, kinds composing on one idea, namespaced tags as the primitive, `src/kind.typ`, and open standards through the `standard` converter.

## Non-goals

- Do not change `idea-to-json`, `idea-from-json`, `.marrow.typ` or the `<feeds:item>` beacon.
- Do not add a schema to any package other than core, and do not rename courses' own schema (another bird does).
- No `ideas(kind:)` filter parameter; `filter: r => K.id in r.kinds` already works.

## Touches

Touches: core/0.2.1/schema.json, core/0.2.1/schema/idea.schema.json, core/0.2.1/src/kind.typ, core/0.2.1/src/lib.typ, core/0.2.1/src/idea.typ, core/0.2.1/src/data.typ, core/0.2.1/src/serial.typ, core/0.2.1/test/units.typ, core/0.2.1/test/panics.sh, core/0.2.1/test/panic-kind-tag.typ, core/0.2.1/test/panic-kind-name.typ, core/0.2.1/readme.md, CLAUDE.md, courses/0.1.0/schema/course.schema.json, courses/0.1.0/Justfile, courses/0.1.0/readme.md, courses/import/crates/record/tests/record.rs

## Verify

1. `cd core/0.2.1 && just test` succeeds and prints "units OK".
2. `cd core/0.2.1 && bash test/panics.sh` exits 0.
3. `cd courses/0.1.0 && just test && just validate-schema` both succeed.
4. `rg -n 'schema/idea\.schema\.json' -g '!.birds' -g '!target' -g '!build' .` prints nothing.
5. `cd courses/import && cargo test -p rookery-courses-record` passes.