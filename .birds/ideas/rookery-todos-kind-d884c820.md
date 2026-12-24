---
id: rookery-todos-kind-d884c820
short-id: d88
title: Todos kind
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-timeline-schema-and-dated-kind-b305ecd1
closed: true
closed-at: 2026-12-24T10:44:56+01:00
---
## Goal

`@rookery/todos` gets its `schema.json` and the kind `todo` (tag `todo`). `#todo` mints with `kind: TODO-KIND` plus any extra kinds its caller passes, so `#cfp` can mint a note that is a todo AND a cfp. Its timeline log makes it `dated` too, via timeline's `dated`.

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

- Todo tags are FLAT (`todos/0.2.2/src/tags.typ`): `#let TODO-KEY = "todo"` (value `none`); `todo-p<N>` (`none`) for an integer priority `N > 0`, unbounded, where higher is more important; `todo-<type>` (`none`) for type in `#let TYPES = ("task", "bug", "feature", "epic", "chore", "docs", "question")`; `todo-<status>` (`none`) for status in `#let STATUSES = ("in-progress", "deferred", "draft")`; `#let CLOSED-KEY = "todo-closed"` (`none`, present when closed); `#let METADATA-KEY = "todo-metadata"` (a dictionary, only when non-empty); plus `timeline-log` from timeline. `blocked` is derived, never stored.
- `#let todo(` (`todos/0.2.2/src/todo.typ`, around line 125) takes `priority, type, status, active, metadata, tags, done, timeline, ..args`. It mints with `let mint = dated(idea)` (around line 202) and `mint(name, timeline: log, tags: all-tags, ..args.named(), full)` (two calls, for named and unnamed todos). After the precondition birds, `dated`'s closure takes `kind:` and appends timeline's `DATED-KIND` when a log is present.
- `todo.typ` imports `@rookery/core:0.2.1` (`idea, _merge-base-tags, _norm`) and `@rookery/timeline:0.2.1` (`CLOSED-STAGE, dated`). `src/lib.typ` has `#import "todo.typ": *`.
- `todos/0.2.2/typst.toml` declares `core = ">=0.2.0, <0.3.0"`.
- Tests: `cd todos/0.2.2 && just test` (`test/units.typ`, which imports `/src/lib.typ`, and `test/panics.sh`).

## Steps

1. Create `todos/0.2.2/schema.json`: `$id` `https://tangled.org/fcl.ohrg.org/rookery/todos/0.2.2/schema.json`; `$defs/todo` constraining `tags` with properties `todo`, `todo-closed` and one per TYPES and STATUSES entry (`todo-task` and so on), all `{"type": "null"}`; `todo-metadata` `{"type": "object"}`; patternProperties `"^todo-p[1-9][0-9]*$": {"type": "null"}`; required `["todo"]`. Add `"x-rookery": {"kinds": {"todo": {"tag": "todo", "standard": {"name": "JSCalendar Task", "uri": "https://www.rfc-editor.org/rfc/rfc8984#section-2.2"}}}}`. The converter itself is the separate bird "Todo to JSCalendar Task"; declaring the standard here is fine.
2. Create `todos/0.2.2/src/kind.typ` with `#let TODO-KIND = kind(json("../schema.json"), "todo")`, and export it from `src/lib.typ`.
3. In `#todo`, add the named parameter `kind: none` (extra kinds, one or an array). Pass `kind: (TODO-KIND,) + <extra kinds as an array>` to both `mint(..)` calls.
4. Raise the core range in `todos/0.2.2/typst.toml` to `core = ">=0.2.1, <0.3.0"`.
5. Create `todos/0.2.2/test/events.typ` with three todos: open with priority 3 and type `bug`; closed (`done:` a date); with a `deadline:`. End with `#context [#metadata(events()) <rookery-events>]`.
6. In `test/units.typ`, assert that a todo with a deadline has `kinds == (TODO-KIND.id, DATED-KIND.id)` (or the order `dated` produces; assert membership of both if the order differs), and one without a log has `kinds == (TODO-KIND.id,)`.
7. Add a short "Kind" paragraph to `todos/0.2.2/readme.md`.

## Non-goals

- No JSCalendar converter here.
- Do not rename or restructure any todo tag.

## Touches

Touches: todos/0.2.2/schema.json, todos/0.2.2/src/kind.typ, todos/0.2.2/src/lib.typ, todos/0.2.2/src/todo.typ, todos/0.2.2/typst.toml, todos/0.2.2/test/events.typ, todos/0.2.2/test/units.typ, todos/0.2.2/readme.md

## Verify

1. `cd todos/0.2.2 && just test` succeeds.
2. `just validate-schemas` exits 0 and lists `todos/0.2.2/schema.json` and three events from `todos/0.2.2/test/events.typ`.
3. `just check-versions` succeeds.
4. `cd cfps/0.2.2 && just test` still succeeds.