---
id: rookery-timeline-schema-and-dated-kind-b305ecd1
short-id: b3
title: Timeline schema and dated kind
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-validate-every-schema-json-98c34a13
closed: true
closed-at: 2026-12-24T10:43:33+01:00
---
## Goal

`@rookery/timeline` gets its `schema.json` and a kind of its own, `dated`, whose tag is `timeline-log`. A note that carries a timeline log, whatever else it is, declares the `dated` kind, so a JSON consumer knows how to read that tag. `dated(mint)` adds the kind automatically. This is the first case of kinds composing: a todo will be both `todo` and `dated`.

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


## Facts (anchors run at filing)

- `#let LOG-KEY` (`timeline/0.2.1/src/fragment.typ`, around line 14) is `"timeline-log"`. The tag's value is an ARRAY of entry dictionaries, sorted by timestamp. `#let _norm-entry(stage, given)` (around line 122) makes each entry `(..given, stage: <string>)` with a mandatory `timestamp` datetime, an optional `note` (content or string), and any other free keys kept verbatim. Reserved stages include `scheduled`, `deadline` and `closed`; packages add others (`activated`, `occurred`).
- In JSON, core's `_json-value` writes a datetime as `YYYY-MM-DD` (no time) or `YYYY-MM-DDTHH:MM:SS` (floating, no `Z`; the precondition chain made it so), and content as plain text.
- `#let timeline-tags(` (around line 214) returns `(:)` when given nothing, else `(timeline-log: <entries>)`.
- `#let dated(mint) = {` (around line 286) returns `(scheduled: none, deadline: none, timeline: none, tags: none, ..args) => mint(tags: normalize-tags(tags) + timeline-tags(..), ..args)`.
- `timeline/0.2.1/typst.toml` declares `core = ">=0.2.0, <0.3.0"` under `[tool.rookery.requires]`; `kind` exists only from core 0.2.1.
- Tests: `timeline/0.2.1/test/units.typ` (imports `/src/lib.typ`), run by `cd timeline/0.2.1 && just test`.

## Steps

1. Create `timeline/0.2.1/schema.json`: `$id` `https://tangled.org/fcl.ohrg.org/rookery/timeline/0.2.1/schema.json`; `$defs/entry` = an object requiring `stage` (string) and `timestamp` (string matching `^\d{4}-\d{2}-\d{2}(T\d{2}:\d{2}:\d{2})?$`, floating time, no `Z`), with optional `note` (string) and optional `zone` (string: an IANA name or `AoE`) and `additionalProperties: true`; `$defs/dated` = `{"properties": {"tags": {"properties": {"timeline-log": {"type": "array", "items": {"$ref": "#/$defs/entry"}}}, "required": ["timeline-log"]}}}`; `"x-rookery": {"kinds": {"dated": {"tag": "timeline-log"}}}`.
2. Create `timeline/0.2.1/src/kind.typ` with `#let DATED-KIND = kind(json("../schema.json"), "dated")` (import `kind` from `@rookery/core:0.2.1`), and export it from `src/lib.typ`.
3. In `dated(mint)`'s returned closure, add a named parameter `kind: none`. Compute the fragment once. If the fragment is non-empty, pass `kind: <the caller's kinds as an array> + (DATED-KIND,)` to `mint`; otherwise pass the caller's `kind` through unchanged. Normalize the caller's kind with `if kind == none { () } else if type(kind) == array { kind } else { (kind,) }`, and pass `none` when the result is empty.
4. Raise the core range in `timeline/0.2.1/typst.toml` to `core = ">=0.2.1, <0.3.0"`.
5. Create `timeline/0.2.1/test/events.typ`: import `/src/lib.typ` and `@rookery/core:0.2.1`'s `idea` and `events`, mint one `dated(idea)` note with a `deadline:` and one with no timeline arguments, and end with `#context [#metadata(events()) <rookery-events>]`.
6. In `test/units.typ`, assert that the dated note's row has `kinds == (DATED-KIND.id,)` and the undated one has `kinds == ()`.
7. Add a short "Kind" paragraph to `timeline/0.2.1/readme.md`.

## Non-goals

- Do not change the entry shape, `timeline-tags`, or any view.
- No standard converter: a log is not itself an event.

## Touches

Touches: timeline/0.2.1/schema.json, timeline/0.2.1/src/kind.typ, timeline/0.2.1/src/lib.typ, timeline/0.2.1/src/fragment.typ, timeline/0.2.1/typst.toml, timeline/0.2.1/test/events.typ, timeline/0.2.1/test/units.typ, timeline/0.2.1/readme.md

## Verify

1. `cd timeline/0.2.1 && just test` succeeds.
2. `just validate-schemas` exits 0 and lists `timeline/0.2.1/schema.json` and the events of `timeline/0.2.1/test/events.typ`.
3. `just check-versions` succeeds.
4. `cd todos/0.2.2 && just test` and `cd cfps/0.2.2 && just test` still succeed (both mint through `dated`).