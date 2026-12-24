---
id: rookery-courses-unpack-record-into-tags-09100a4a
short-id: '091'
title: Courses unpack record into tags
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-validate-every-schema-json-98c34a13
- blocked-by:rookery-decide-course-scalars-tags-or-data-a768cb45
closed: false
---
## Goal

Tags are rookery's metadata primitive, so a course's scalar facts should be tags, not only fields buried in `data`. `#course` copies them from the registrar record into `course-*` tags at mint time. The catalog views read tags. The course kind in `courses/0.1.0/schema.json` describes those tags. The registrar record (`data`) and the importer's output stay unchanged: nested material such as meetings, weeks and assignments stays in `data`, which is what `data` is for.

Paths are relative to the project root. Edit `courses/0.1.0` in place. Read `CLAUDE.md` "Comment style" first. Precondition: the bird "Validate every schema.json" has landed; check that `rg -nF 'validate-schemas:' Justfile` gives one hit and that `courses/0.1.0/schema.json` has a `$defs/course` with a `tags` part. If not, stop and report. Run `just link-cache` at the root first so `@rookery/core:0.2.1` resolves to this checkout.

## The kind contract (shared by every bird labelled `feat-idea-kinds`)

This is the design the whole batch implements. Restated in every bird so each stands alone.

- **One schema per package, at a fixed path.** Every package that defines a kind of note, or a tag other packages reuse, ships `<pkg>/<version>/schema.json` (JSON Schema draft 2020-12) next to its `typst.toml`. Its `$id` is exactly `https://tangled.org/fcl.ohrg.org/rookery/<pkg>/<version>/schema.json`. `just bump` already rewrites `<pkg>/<old>` path strings in a copied directory, so the `$id` and any `$ref` follow a version bump with no extra work.
- **Core's `schema.json` is the base idea shape** (`name`, `title`, `tags`, `created`, `from`, `descends`, `href`, `body`, `data`, and an optional `$schema` string), as its top-level schema.
- **A kind is a `$defs` entry.** A package's kinds live at `$defs/<kind-name>` and are listed in a top-level `"x-rookery": {"kinds": {"<kind-name>": {"tag": "<tag>", "standard": {"name": "...", "uri": "..."}}}}` (`standard` optional; see below). A kind def has the shape `{"allOf": [{"$ref": "<core schema $id>"}, {"properties": {"tags": {"properties": {...}, "patternProperties": {...}, "required": ["<tag>"]}}}]}`. JSON Schema 2020-12 ignores unknown keywords, so `x-rookery` is legal.
- **Tags are the metadata primitive.** A kind describes its fields as TAGS (tag name -> value). `data` stays only for nested payload that cannot reasonably be a tag.
- **Loading a schema.** A Typst package can only read files inside itself, so each package loads its own: `src/kind.typ` holds `#let _SCHEMA = json("../schema.json")` and `#let <NAME>-KIND = kind(_SCHEMA, "<kind-name>")`, using core's `kind`. The constant is exported from the package's `lib.typ`, and the package's constructor passes `kind: <NAME>-KIND` to core's `idea(..)`.
- **`kind(schema, name, standard: none)`** (core) returns `(id: schema.at("$id") + "#/$defs/" + name, tag: <the declared tag>, standard: standard)`. `standard` is `none` or a function `row => dictionary`, the converter to the kind's open standard.
- **`#idea(kind: none)`** (core) asserts that the merged tags contain `kind.tag`, then records `kind: kind.id` on the registry record and on every `ideas()` row.
- **The wire** (core). `idea-event(row)` is `idea-to-json(row)` plus `"$schema": <core's $id>` and `"kinds": row.kinds`. `events(kind: none, as: "rookery", ..)` returns a plain array of those, optionally only ideas having `kind`; with `as: "standard"` it returns that kind's `standard` converter output instead. `jscal-local(dt)` and `jscal-utc(dt)` (core) format datetimes the way JSCalendar wants them, for every converter.
- **Feeds** (core). `idea-source(kind: none, tagged: none, where: none, updated: none, calendar: false)` returns a `@rheo/feeds` source (`cfg => entries`) built on `ideas()`, so a project advertises one feed per kind with `sources: (idea-source(kind: TODO-KIND),)`. Core never imports feeds; the source is only the shape feeds calls. With `calendar: true` each entry also carries the kind's `standard` output as `calendar`, which `@rheo/feeds`'s `format: "ics"` writes as iCalendar text. The `<feeds:item>` beacon is not part of the contract.
- **Open standards where one exists.** A kind maps to an existing open standard through its `standard` converter, never by renaming its tags. The tags stay the rookery-native, filterable form. The standards chosen are: todo and cfp to JSCalendar `Task` (RFC 8984, the JSON form of iCalendar VTODO); meeting to JSCalendar `Event`; citation to CSL-JSON. Course waits for the `@rookery/events` package (birds labelled `feat-events`), which also picks JSCalendar. Rookery-only facts in a JSCalendar object go under the vendor prefix `fcl.ohrg.org:<name>`, which is how RFC 8984 §3.3 names an extension; the same doc uses it.

## The tags (decided at filing)

Each tag is written ONLY when its source field is present and not null, and ONLY when the record's own `tags` lack that key (the caller's tags win, as for the existing `course`/`school-`/`term-` tags).

| tag | value | from `data.` |
| --- | --- | --- |
| `course-school` | string | `school` |
| `course-term` | string | `termCode` |
| `course-term-label` | string | `termLabel` |
| `course-code` | string | `courseCode` |
| `course-section` | string | `section` |
| `course-instructors` | array of strings (omit when empty) | `instructors` |
| `course-url` | string | `url` |
| `course-registrar-key` | string | `registrarKey` |
| `course-withdrawn` | null (presence tag) | present when `withdrawnAt` is not null |

The existing presence tags `course`, `school-<school>` and `term-<termCode>` stay as they are; feed filters and search pills use them.

## Facts (anchors run at filing)

- `#let course(record, body: auto, ..args)` in `courses/0.1.0/src/course.typ` builds `let added = (course: none, "school-" + data.school: none)` (`rg -nF 'let added = (course: none' courses/0.1.0/src`) and inserts each key only if it is absent from `tags`. Extend that same `added` dictionary.
- `#let course-sections()` in `src/sections.typ` reads `row.data.school`, `data.termCode` and `data.termLabel`, and skips a row whose `data.school` is not a string (`rg -nF 'let data = row.at("data", default: none)' courses/0.1.0/src/sections.typ`). Rows come from `ideas(tagged: "course", values: true)` and carry `tags-dict`.
- `#let _row(row)` in `src/table.typ` reads `d.withdrawnAt`, `d.section`, `d.instructors` and `d.meetings` (`rg -nF 'let d = row.data' courses/0.1.0/src`). `#let courses-table(` matches rows to sections on `d.school` and `d.termCode` (`rg -nF 'd.at("school", default: none) == s.school' courses/0.1.0/src`).
- `#let course-updated(row)` reads `data.updatedAt`; leave it.
- Tests: `courses/0.1.0/test/units.typ`, `test/sections.typ` and `test/view.typ`, all run by `cd courses/0.1.0 && just test`.

## Steps

1. In `#course`, add the table's tags to `added`.
2. In `course-sections()`, read school, term and term label from `row.tags-dict` (`course-school`, `course-term`, `course-term-label`) instead of `row.data`, and skip a row without a string `course-school`. The returned section dictionaries keep exactly their current keys and values.
3. In `table.typ`, read section, instructors and withdrawn-ness from tags (`course-section`, `course-instructors`, presence of `course-withdrawn`), and match rows to sections on `course-school` and `course-term`. Keep reading `meetings` from `data`.
4. In `courses/0.1.0/schema.json`, in `$defs/course`'s `tags.properties`, add the nine tags with the value types in the table (`{"type": "null"}` for `course-withdrawn`; `{"type": "array", "items": {"type": "string"}}` for `course-instructors`; `{"type": "string"}` for the rest). None of them is required.
5. Tests: in `test/units.typ`, assert that a course minted from `test/fixtures/sample.json` carries `course-school` and `course-code` equal to the record's `school` and `courseCode`, and that a record with its own `course-school` tag keeps it. `test/sections.typ` must pass unchanged; if it fails, the reader rewrite is wrong, not the test.
6. Update `courses/0.1.0/readme.md` with a short table of the derived tags.

## Non-goals

- Do not remove any field from `data`, and do not change `$defs/record` or anything under `courses/import`.
- Do not touch `course-updated`, `view.typ` or `course-block`.
- Do not rename the existing `school-`/`term-` presence tags.

## Touches

Touches: courses/0.1.0/src/course.typ, courses/0.1.0/src/sections.typ, courses/0.1.0/src/table.typ, courses/0.1.0/schema.json, courses/0.1.0/test/units.typ, courses/0.1.0/readme.md

## Verify

1. `cd courses/0.1.0 && just test` succeeds.
2. `just validate-schemas` at the root exits 0, including the events from `courses/0.1.0/test/events.typ` (which now carry the new tags).
3. `rg -n 'row\.data|let d = ' courses/0.1.0/src/sections.typ` prints nothing.