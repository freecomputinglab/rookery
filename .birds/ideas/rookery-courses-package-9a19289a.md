---
id: rookery-courses-package-9a19289a
short-id: 9a1
title: Courses package
created-at: 2026-12-23T15:10:16+01:00
priority: 2
labels:
- feat-courses
deps:
- blocked-by:rookery-json-to-idea-bd19e6af
closed: true
closed-at: 2026-12-23T17:48:52+01:00
---
## Goal

Create a new rookery package, `@rookery/courses` at `courses/0.1.0/`, that models one university course SECTION as a rookery idea. It carries the same detail as the fledgling course record it replaces, is stored as JSON that matches a JSON Schema, and is minted through core's `idea-from-json`. A course's registrar-owned data (code, meetings, instructors…) lives in a JSON file an importer can refresh. Prose the owner writes lives in the Typst file that loads it, so a refresh never touches the owner's writing.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Read `CLAUDE.md` ("Versioning", "Comment style", "Pure-Typst packages") first. Model the package on `cfps/0.2.1/` (pure Typst: `typst.toml`, `Justfile`, `readme.md`, `.gitignore`, `src/`, `test/{units.typ,view.typ,check.sh}`), copying its layout and manifest shape.

Preconditions (stop and report if any is false): `core/0.2.1/schema/idea.schema.json` exists; `rg -nF '#let idea-from-json(' core/0.2.1/src` has one hit; `rg -nF 'data: rec.at("data"' core/0.2.1/src/state.typ` has one hit. Tests here import `@rookery/core:0.2.1` through the Typst package cache, which `just link-cache` points at the MAIN checkout (it refuses to run inside a flight), so core 0.2.1 must already have landed. Check with `ls ~/.cache/typst/packages/rookery/core/0.2.1/typst.toml`.

## The course record (port of fledgling's `CourseRecord`)

Source of truth for the fields: `/home/lox/code/_other/fledgling/crates/store/src/record.rs` (`pub struct CourseRecord`, `Meeting`, `Weekday`, `Week`, `Reading`, `Assignment`) and `/home/lox/code/_other/fledgling/docs/course-format.md`. Read them (read-only). A course file is an IDEA JSON (core schema) whose `data` is the course record:

```json
{
  "$schema": "https://tangled.org/fcl.ohrg.org/rookery/courses/0.1.0/schema/course.schema.json",
  "name": "nyu-1268-econ-ub-2-001",
  "title": "ECON-UB 2 Intro to Macroeconomics",
  "tags": {"course": null, "school-nyu": null, "term-1268": null},
  "created": "2026-12-23T10:00:00Z",
  "data": {
    "schemaVersion": 1,
    "school": "nyu",
    "termCode": "1268", "termLabel": "Fall 2026",
    "registrarKey": "…", "courseCode": "ECON-UB 2", "name": "Intro to Macroeconomics",
    "section": "001", "instructors": ["…"], "description": "…", "url": "https://…",
    "fetchedAt": "…", "detailsFetchedAt": "…", "withdrawnAt": null, "updatedAt": "…",
    "meetings": [{"weekday": "mon", "start": "09:30", "end": "10:45", "location": "…"}],
    "registrarExtra": {"credits": "4"},
    "weeks": [{"number": 1, "date": "2026-09-02", "topic": "…", "notes": "…",
               "readings": [{"id": "smith2020", "text": null, "locator": "pp. 1-20", "label": null, "required": true, "note": null}]}],
    "assignments": [{"title": "…", "due": "2026-10-01", "week": 4, "weight": 0.2, "description": "…"}]
  }
}
```

Keep fledgling's camelCase keys, types and optionality inside `data` exactly (required: `schemaVersion`, `school`, `name`). Drop fledgling's top-level `id` (UUID) and `source` (rookery identity is the idea `name`). Tags are FLAT names (`school-<school>`, `term-<termCode>`), not valued tags, because core's syndication beacon publishes only tag NAMES as Atom categories, and per-school/term feeds filter on those.

## Steps

1. Scaffold `courses/0.1.0/` from `cfps/0.2.1/`: `typst.toml` with `name = "courses"`, `version = "0.1.0"`, a one-line description, `[tool.rheo] min_version` copied from core 0.2.1's manifest, `[tool.rheo.html] css_stylesheet = "src/courses.css"`, and `[tool.rookery.requires] core = ">=0.2.1, <0.3.0"`. Justfile `default` echo and `test` recipe in the same shape as cfps's.
2. `courses/0.1.0/schema/course.schema.json`: draft 2020-12, `$id` as in the example above, `allOf: [{"$ref": "https://tangled.org/fcl.ohrg.org/rookery/core/0.2.1/schema/idea.schema.json"}, {"properties": {"data": <course record schema>}, "required": ["data"]}]`. The course record schema lists every field above with types; `weekday` is an enum `mon..sun`; `start`/`end` match `^[0-2][0-9]:[0-5][0-9]$`; datetimes are RFC 3339 strings; `due`/`date` are `YYYY-MM-DD`; `weight` is a number in [0,1]; a reading needs `id` or `text` (`anyOf`).
3. `courses/0.1.0/src/course.typ`:
   - `course(record, body: auto, ..args)`: asserts `record.data` exists with `school` and `name` (message names `@rookery/courses`); adds tags `course`, `school-<school>`, `term-<termCode>` (term tag only when `termCode` is set) to `record.tags`; mints with core's `idea-from-json(record, body: <rendered>, ..args)`. `rendered` is the course block (step 4) followed by `body` when `body` is content. Usage in a project file: `#course(json("courses/nyu/1268/econ-ub-2-001.json"))[Owner's notes.]`.
   - `course-updated(row)`: returns `_date-from-json`-parsed `row.data.updatedAt` when present, else `row.created`. Projects pass it as `#show: rookery.with(syndicate: (updated: course-updated))`. Core's `_syndicate-updated` hands it a row with `created`, `tags-dict`, `data`. Reuse core's date parser if exported; if it is underscore-private and not importable, import it by name anyway (rookery packages already import underscore names from core, e.g. cfps imports `_merge-base-tags`).
4. `courses/0.1.0/src/view.typ`: renders a course: a header line (course code, section, term label); instructors; a meetings table (weekday, start–end, location); description; a link to `url`; `registrarExtra` as a key/value list; weeks (number, date, topic, notes, readings — a reading shows `text` or `id`, then `locator`, `(required)`); assignments (title, due, weight as %). Omit any block whose data is empty. Withdrawn courses (`withdrawnAt` set) show a "withdrawn" marker. Class names prefixed `rookery-course-`; styles in `src/courses.css`.
5. `src/lib.typ` exports `course`, `course-updated`.
6. Tests: `test/fixtures/sample.json` (a full record like the example), `test/units.typ` asserting the tags added, `course-updated` on a row with and without `updatedAt`, and that a record missing `data.school` panics (`panics` via a separate small file if the repo's pattern needs one; see how cfps or core test panics). `test/view.typ` + `test/check.sh` asserting the meetings table and a reading render (grep the HTML, in cfps's style).
7. `readme.md`: what a course is, the JSON-plus-prose split, the schema path, `course(..)`, `course-updated`.

## Non-goals

- No importer, no Rust (separate birds under `courses/import/`).
- No listing/table of many courses and no feed helpers (next bird).
- Do NOT register the package in `CLAUDE.md`, `.tangled/workflows/`, `example/` or `site/` (separate bird).
- Do not modify core.

## Verify

```
cd courses/0.1.0 && just test
python3 -c "import json; json.load(open('courses/0.1.0/schema/course.schema.json')); json.load(open('courses/0.1.0/test/fixtures/sample.json'))"
just check-versions
```

(the last two from the repo root) all exit 0, and `check-versions` reports one more manifest than before.

Touches: courses/0.1.0/