---
id: rookery-meetings-kind-1b5196a1
short-id: 1b
title: Meetings kind
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-timeline-schema-and-dated-kind-b305ecd1
closed: false
---
## Goal

`@rookery/meetings` gets its `schema.json` and the kind `meeting` (tag `meeting`). A meeting mints with `kind: MEETING-KIND`, plus timeline's `DATED-KIND` whenever its tags carry a `timeline-log`. The meeting's people are described as tags.

Paths are relative to the project root. The package directory named below has no release tag, so edit it in place (no version bump). Read `CLAUDE.md` "Comment style" before writing any comment. Run `just link-cache` at the root first so `@rookery/*` imports resolve to this checkout. Precondition: the bird "Validate every schema.json" has landed; check that `rg -nF 'validate-schemas:' Justfile` and `rg -nF '#let kind(schema, name' core/0.2.1/src` each give one hit. If either is missing, stop and report.

## The kind contract (shared by every bird labelled `feat-idea-kinds`)

This is the design the whole batch implements. It is restated in every bird so each stands alone. The aim is that every rookery idea serializes to ONE JSON shape. Kinds of idea compose on a single note (a cfp is also a todo; a course will also be an event), and a consumer such as the planned rookery TUI or the static JSON API reads every idea the same way, using the kinds it knows and ignoring the ones it does not.

- **One schema per package, at a fixed path.** Every package that defines a kind of note, or a tag other packages reuse, ships `<pkg>/<version>/schema.json` (JSON Schema draft 2020-12) next to its `typst.toml`. Its `$id` is exactly `https://tangled.org/fcl.ohrg.org/rookery/<pkg>/<version>/schema.json`. `just bump` already rewrites `<pkg>/<old>` path strings in a copied directory, so `$id`s and `$ref`s follow a version bump.
- **Core's `schema.json` is THE idea shape**: `name`, `title`, `tags`, `created`, `from`, `descends`, `href`, `body`, `data`, `kinds` (an array of kind URIs, default `[]`), and an optional `$schema` string. Every serialized idea, of any kind or of several, validates against it.
- **A kind is a `$defs` entry that constrains TAGS only.** A package's kinds live at `$defs/<kind-name>` and are listed in a top-level `"x-rookery": {"kinds": {"<kind-name>": {"tag": "<tag>", "standard": {"name": "...", "uri": "..."}}}}` (`standard` is optional). A kind def has the shape `{"properties": {"tags": {"properties": {...}, "patternProperties": {...}, "required": ["<tag>"]}}}`, plus `"properties": {"data": ...}` only if the kind owns `data`. It does NOT `$ref` core. Composition is `allOf` over core plus each of the idea's kinds, so two kinds on one idea never fight over a top-level `additionalProperties`. JSON Schema 2020-12 ignores unknown keywords, so `x-rookery` is legal.
- **Tags are the metadata primitive, namespaced per kind** (`todo-*`, `cfp-*`, `course-*`, `meeting-*`, `citation-*`, `timeline-log`), so kinds compose without colliding. `data` stays only for nested payload that cannot reasonably be a tag; at most one kind on an idea may own `data`.
- **Loading a schema.** A Typst package can only read files inside itself, so each package loads its own: `src/kind.typ` holds `#let _SCHEMA = json("../schema.json")` and `#let <NAME>-KIND = kind(_SCHEMA, "<kind-name>")`, using core's `kind`. The constant is exported from the package's `lib.typ`, and the package's constructor passes it to core's `idea(kind: ..)`.
- **`kind(schema, name, standard: none)`** (core) returns `(id: schema.at("$id") + "#/$defs/" + name, tag: <the declared tag>, standard: standard)`. `standard` is `none` or a function `row => dictionary`, the converter to the kind's open standard.
- **`#idea(kind: none)`** (core) takes a kind or an array of kinds. It asserts that the merged tags contain each kind's tag, then records `kinds: (<ids>)` (always an array, possibly empty) on the registry record and on every `ideas()` row.
- **The wire** (core). `idea-event(row)` is `idea-to-json(row)` plus `"$schema": <core's $id>` and `"kinds": row.kinds`. `events(kind: none, as: "rookery", ..)` returns a plain array of those, optionally only ideas having `kind`; with `as: "standard"` it returns that kind's `standard` converter output instead. `jscal-local(dt)` and `jscal-utc(dt)` (core) format datetimes the way JSCalendar wants them, for every converter.
- **Feeds** (core). `idea-source(kind: none, tagged: none, where: none, updated: none, calendar: false)` returns a `@rheo/feeds` source (`cfg => entries`) built on `ideas()`, so a project advertises one feed per kind with `sources: (idea-source(kind: TODO-KIND),)`. Core never imports feeds; the source is only the shape feeds calls. With `calendar: true` each entry also carries the kind's `standard` output as `calendar`, which `@rheo/feeds`'s `format: "ics"` writes as iCalendar text. The `<feeds:item>` beacon is not part of the contract.
- **Open standards where one exists.** A kind maps to an existing open standard through its `standard` converter, never by renaming its tags; the tags stay the rookery-native, filterable form. The standards chosen are: todo (and so cfp) to JSCalendar `Task` (RFC 8984, the JSON form of iCalendar VTODO); meeting to JSCalendar `Event`; citation to CSL-JSON. Course waits for the `@rookery/events` package (birds labelled `feat-events`), which also picks JSCalendar. Rookery-only facts in a JSCalendar object go under the vendor prefix `fcl.ohrg.org:<name>`, as RFC 8984 §3.3 names an extension.


Further precondition: the bird "Timeline schema and dated kind" has landed (`rg -nF 'DATED-KIND' timeline/0.2.1/src` hits).

## Facts (anchors run at filing)

- `meetings/0.2.1/src/lib.typ`: `#let MEETING-KEY = "meeting"` (value `none`); `#let MEETING-WITH-KEY = "meeting-with"` (an ARRAY of idea-name strings, set only when non-empty); `#let OCCURRED-STAGE = "occurred"` (written into the timeline log by `on:`).
- Inside `#let meetings(..names, today:)`, the factory sets `let mint = core.idea` (around line 132), builds `let all-tags = core._merge-base-tags(` (around line 186), adds `all-tags += tl.timeline-tags(..)` (around line 191), and mints in three branches: `mint(auto-name, tags: all-tags, ..)`, `mint(tags: all-tags, ..)` and `mint(name, tags: all-tags, created: resolved-created, ..derived, ..args.named(), full)` (`rg -nF 'mint(name, tags: all-tags' meetings/0.2.1/src`, one hit). `core` and `tl` are module aliases for `@rookery/core:0.2.1` and `@rookery/timeline:0.2.1`.
- `meetings/0.2.1/typst.toml` declares `core = ">=0.2.0, <0.3.0"` and `timeline = ">=0.2.0, <0.3.0"`.
- Tests: `cd meetings/0.2.1 && just test` (`test/units.typ` imports `/src/lib.typ`).

## Steps

1. Create `meetings/0.2.1/schema.json`: `$id` `https://tangled.org/fcl.ohrg.org/rookery/meetings/0.2.1/schema.json`; `$defs/meeting` constraining `tags`: `meeting` `{"type": "null"}`, `meeting-with` `{"type": "array", "items": {"type": "string"}}`, required `["meeting"]`. Add `"x-rookery": {"kinds": {"meeting": {"tag": "meeting", "standard": {"name": "JSCalendar Event", "uri": "https://www.rfc-editor.org/rfc/rfc8984#section-2.1"}}}}`.
2. Create `meetings/0.2.1/src/kind.typ` with `#let MEETING-KIND = kind(json("../schema.json"), "meeting")`, and export it from `src/lib.typ`.
3. After the `all-tags += tl.timeline-tags(..)` line, compute `let kinds = (MEETING-KIND,) + if "timeline-log" in all-tags { (tl.DATED-KIND,) } else { () }`, and pass `kind: kinds` in all three `mint(..)` calls. Assert that `"kind" not in args.named()`, with a message naming `@rookery/meetings`.
4. Raise both ranges in `meetings/0.2.1/typst.toml` to `>=0.2.1, <0.3.0`.
5. Create `meetings/0.2.1/test/events.typ`: one meeting with `with:` two people and `on:` a date, one with neither; then `#context [#metadata(events()) <rookery-events>]`.
6. In `test/units.typ`, assert the first meeting's row has both kind ids and the second only `MEETING-KIND.id`.
7. Add a short "Kind" paragraph to `meetings/0.2.1/readme.md`.

## Non-goals

- No JSCalendar converter here (a separate bird).
- Do not change the tag shapes or the rendered meeting.

## Touches

Touches: meetings/0.2.1/schema.json, meetings/0.2.1/src/kind.typ, meetings/0.2.1/src/lib.typ, meetings/0.2.1/typst.toml, meetings/0.2.1/test/events.typ, meetings/0.2.1/test/units.typ, meetings/0.2.1/readme.md

## Verify

1. `cd meetings/0.2.1 && just test` succeeds.
2. `just validate-schemas` exits 0 and lists `meetings/0.2.1/schema.json` and two events from `meetings/0.2.1/test/events.typ`.
3. `just check-versions` succeeds.