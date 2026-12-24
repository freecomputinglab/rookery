---
id: rookery-cfps-kinds-f19db50e
short-id: f1
title: Cfps kinds
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-todo-to-jscalendar-task-0422d6d7
closed: true
closed-at: 2026-12-24T10:53:32+01:00
---
## Goal

`@rookery/cfps` gets its `schema.json` with two kinds: `cfp` (tag `cfp`) and `venue` (tag `venue`). A cfp is minted through `#todo`, so it carries three kinds at once (todo, cfp, and dated when it has a deadline), which is the composition the kind contract exists for. A cfp's open-standard form is the todo's JSCalendar `Task` plus vendor properties.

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


Further preconditions: the birds "Todos kind" and "Todo to JSCalendar Task" have landed. Check that `rg -nF 'TODO-KIND' todos/0.2.2/src` and `rg -nF '#let todo-to-jscalendar(' todos/0.2.2/src` each hit.

## Facts (anchors run at filing)

- `let cfp(` in `cfps/0.2.2/src/cfp.typ` (around line 235) has a positional/named parameter literally called `kind`, meaning the VENUE kind (a key of `kinds:`). Inside `cfp.typ`, the name `kind` is therefore shadowed. Do NOT import core's `kind` function into `cfp.typ`; build kinds in `src/kind.typ` and import only the constants.
- cfp's own tags: `let own = ((VENUE-KEY + "-" + kind): none, (CFP-KEY): none)` (around line 280), plus `cfp-id` (string, the name), `cfp-venue` (string, when set), `submission-apply` and `submission-work` (values, when set; rendered as url or path, so in practice strings), and `submission-estimated` (`none`, when `estimated: true`). It mints via `todo(` (around line 351) with `tags: own + normalize-tags(tags)` and `..args.named()`.
- `#let venue(name, title: auto` (around line 140) mints with `idea(name, ..., tags: _merge-base-tags(VENUE-KEY, own + normalize-tags(tags)), ..)`. Venue tags: `venue` (`none`), `venue-call` (a value, in practice a string), `venue-school` (an array of idea names), and `venue-<kind>` (`none`) on a cfp.
- After the precondition bird, `#todo` takes `kind:` (extra kinds) and adds its own `TODO-KIND`.
- `cfps/0.2.2/typst.toml` declares `core = ">=0.2.0, <0.3.0"`.
- Tests: `cd cfps/0.2.2 && just test` (`test/units.typ` imports `/src/lib.typ`).

## Steps

1. Create `cfps/0.2.2/schema.json`: `$id` `https://tangled.org/fcl.ohrg.org/rookery/cfps/0.2.2/schema.json`.
   - `$defs/cfp` constrains `tags`: `cfp` (null), `cfp-id` (string), `cfp-venue` (string), `submission-apply` and `submission-work` (string), `submission-estimated` (null); patternProperties `"^venue-(?!call$|school$)": {"type": "null"}`; required `["cfp", "cfp-id"]`.
   - `$defs/venue` constrains `tags`: `venue` (null), `venue-call` (string), `venue-school` (array of strings); required `["venue"]`.
   - `"x-rookery": {"kinds": {"cfp": {"tag": "cfp", "standard": {"name": "JSCalendar Task", "uri": "https://www.rfc-editor.org/rfc/rfc8984#section-2.2"}}, "venue": {"tag": "venue"}}}`.
   - If `just validate-schemas` shows `submission-apply`/`submission-work`/`venue-call` holding non-strings in tests, widen those to `{}` and say so in the readme.
2. Create `cfps/0.2.2/src/kind.typ`: `#let CFP-KIND = kind(_SCHEMA, "cfp", standard: cfp-to-jscalendar)` and `#let VENUE-KIND = kind(_SCHEMA, "venue")`. `cfp-to-jscalendar(row)` returns `todo-to-jscalendar(row)` plus `"fcl.ohrg.org:cfp-venue"`, `"fcl.ohrg.org:submission-apply"` and `"fcl.ohrg.org:submission-work"` when those tags are present. Export both kinds and the converter from `src/lib.typ`.
3. In `cfp`, pass `kind: CFP-KIND` to `todo(..)`. In `venue`, pass `kind: VENUE-KIND` to `idea(..)`.
4. Raise the core range in `cfps/0.2.2/typst.toml` to `core = ">=0.2.1, <0.3.0"`.
5. Create `cfps/0.2.2/test/events.typ`: one venue and one cfp with a deadline at that venue (follow `test/units.typ` for the call shapes), then `#context [#metadata(events()) <rookery-events>]`.
6. In `test/units.typ`, assert that the cfp's row `kinds` contains `TODO-KIND.id`, `CFP-KIND.id` and timeline's `DATED-KIND.id`, and that the venue's row has `kinds == (VENUE-KIND.id,)`.
7. Add a short "Kinds" paragraph to `cfps/0.2.2/readme.md`.

## Non-goals

- No venue standard (no open standard fits a call-for-papers venue).
- Do not change the rendered cfp or venue.

## Touches

Touches: cfps/0.2.2/schema.json, cfps/0.2.2/src/kind.typ, cfps/0.2.2/src/lib.typ, cfps/0.2.2/src/cfp.typ, cfps/0.2.2/typst.toml, cfps/0.2.2/test/events.typ, cfps/0.2.2/test/units.typ, cfps/0.2.2/readme.md

## Verify

1. `cd cfps/0.2.2 && just test` succeeds.
2. `just validate-schemas` exits 0, and the cfp event validates against core, todo, cfp and dated together.
3. `just check-versions` succeeds.