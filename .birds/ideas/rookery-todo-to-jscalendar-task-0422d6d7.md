---
id: rookery-todo-to-jscalendar-task-0422d6d7
short-id: '04'
title: Todo to JSCalendar Task
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-todos-kind-d884c820
- blocked-by:rookery-timeline-stages-carry-a-zone-bd369655
closed: true
closed-at: 2026-12-24T10:47:31+01:00
---
## Goal

A todo converts to the open standard for tasks: a JSCalendar `Task` (RFC 8984 §2.2, the JSON form of iCalendar's VTODO). `TODO-KIND` gets that converter as its `standard`, so `events(kind: TODO-KIND, format: "standard")` returns JSCalendar objects any calendar tool can read, and `@rheo/feeds`'s `format: "ics"` can write them as a calendar. Dates are formatted with core's `jscal-local`/`jscal-utc`.

Paths are relative to the project root. The package directory named below has no release tag, so edit it in place (no version bump). Read `CLAUDE.md` "Comment style" before writing any comment. Run `just link-cache` at the root first so `@rookery/*` imports resolve to this checkout. Precondition: the bird "Validate every schema.json" has landed; check that `rg -nF 'validate-schemas' Justfile` and `rg -nF '#let kind(schema, name' core/0.2.1/src` each give one hit. If either is missing, stop and report.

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


Further precondition: the bird "Todos kind" has landed (`rg -nF 'TODO-KIND' todos/0.2.2/src` hits `src/kind.typ`).

## Facts (anchors run at filing)

- RFC 8984 property types: `LocalDateTime` is `YYYY-MM-DDTHH:MM:SS` with no zone (a floating time when `timeZone` is absent); `UTCDateTime` is the same with a trailing `Z`. A `Task` has `@type: "Task"` and `uid` (mandatory), plus `title`, `start` (LocalDateTime), `due` (LocalDateTime), `showWithoutTime` (boolean), `priority` (integer 0-9, where 0 is undefined, 1 highest, 9 lowest), `progress` (`needs-action`, `in-process`, `completed`, `failed`, `cancelled`), `keywords` (an object of string -> `true`), `created` (UTCDateTime). A vendor property is named `<domain>:<name>`; here `fcl.ohrg.org:<name>`.
- A todo's tags are as described for `todos/0.2.2/src/tags.typ`: `todo-p<N>` (N > 0, higher is more important), `todo-<type>`, `todo-in-progress`/`todo-deferred`/`todo-draft`, `todo-closed`, plus `timeline-log`.
- Timeline readers in `timeline/0.2.1/src/read.typ` take a TAGS dictionary: `#let scheduled-of(tags)` and `#let deadline-of(tags)` return the stage's datetime or `none` (`rg -nF '#let deadline-of(tags)' timeline/0.2.1/src`). An `ideas(values: true)` row carries its tags as `row.tags-dict`, with Typst values (datetimes stay datetimes).
- A Typst datetime made from a date alone has `hour() == none`.
- Core exports `#let jscal-local(dt)` (returns `(value: "YYYY-MM-DDTHH:MM:SS", date-only: <bool>)`) and `#let jscal-utc(dt)` (a string ending `Z`) from `core/0.2.1/src/jscal.typ` (`rg -nF '#let jscal-local(' core/0.2.1/src`, one hit). Import them from `@rookery/core:0.2.1`; do not write date formatting of your own.

## Steps

1. Create `todos/0.2.2/src/standard.typ` with `#let todo-to-jscalendar(row)` returning:
   - `"@type": "Task"`, `uid: row.name`, `title` (plain text of `row.title`, else `row.name`).
   - `start` and `due` from `scheduled-of(row.tags-dict)` and `deadline-of(..)` via `jscal-local`, omitted when `none`. Set `showWithoutTime: true` when every present date is date-only.
   - `priority`: `0` without a `todo-p<N>` tag, else `calc.max(1, 10 - N)` (p9 and above -> 1, p1 -> 9).
   - `progress`: `completed` with `todo-closed`, else `in-process` with `todo-in-progress`, else `needs-action`.
   - `keywords`: every tag name of the row -> `true`.
   - `created` via `jscal-utc(row.created)` when not `none`.
   - `timeZone: jscal-zone(zone-of(row.tags-dict))` when that is not `none` (`zone-of` from `@rookery/timeline:0.2.1`, `jscal-zone` from core).
   - Vendor properties: `"fcl.ohrg.org:priority": N` (raw, when present), `"fcl.ohrg.org:type"` and `"fcl.ohrg.org:status"` (deferred or draft, when present), `"fcl.ohrg.org:href": row.href` when not `none`.
2. In `todos/0.2.2/src/kind.typ`, pass `standard: todo-to-jscalendar` to `kind(..)`. Export `todo-to-jscalendar` from `src/lib.typ`.
3. Tests in `todos/0.2.2/test/units.typ`, inside `context` over minted todos: a p3 bug with deadline 2027-03-04 gives `priority: 7`, `progress: "needs-action"`, `due: "2027-03-04T00:00:00"`, `showWithoutTime: true`, and `keywords` containing `todo-bug`; a closed todo gives `progress: "completed"`; `events(kind: TODO-KIND, format: "standard")` returns one object per todo.
4. Document the mapping (a short table) in `todos/0.2.2/readme.md`.

## Non-goals

- No `.ics` text output (`@rheo/feeds`'s `format: "ics"` lowers JSCalendar to iCalendar).
- No `relatedTo` for dependencies; leave `descends` out of the object.
- Do not change any todo tag.

## Touches

Touches: todos/0.2.2/src/standard.typ, todos/0.2.2/src/kind.typ, todos/0.2.2/src/lib.typ, todos/0.2.2/test/units.typ, todos/0.2.2/readme.md

## Verify

1. `cd todos/0.2.2 && just test` succeeds.
2. `just validate-schemas` exits 0.