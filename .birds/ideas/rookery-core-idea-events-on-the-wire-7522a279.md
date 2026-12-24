---
id: rookery-core-idea-events-on-the-wire-7522a279
short-id: '752'
title: Core idea events on the wire
created-at: 2026-12-24T09:52:21+01:00
priority: 4
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-core-kinds-and-schema-json-6718f829
closed: true
closed-at: 2026-12-24T10:35:24+01:00
---
## Goal

Put core's notion of a kind on the wire. Every note, of any kind or several, becomes a JSON event of ONE shape: core's schema, with a `kinds` array naming the kinds it also conforms to. Core returns those events as a plain array (the API path), converts them to a kind's open standard on request, and gains the two date formatters every JSCalendar converter needs. Feeds are a later bird, "Core idea source for feeds".

Paths are relative to the project root. Edit `core/0.2.1` in place. Read `CLAUDE.md` "Comment style" first. Precondition: the bird "Core kinds and standard schema.json" has landed. Check that `rg -nF '#let kind(schema, name' core/0.2.1/src` gives one hit in `src/kind.typ`, and that `core/0.2.1/schema.json` exists. If not, stop and report.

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

## Facts (anchors run at filing)

- `#let idea-to-json(row) = {` in `core/0.2.1/src/serial.typ` (around line 36) returns `(name, title, tags, created, from, descends, href, body: none, data: row.at("data", default: none))`. `data` is passed through raw. Tag values go through `#let _json-value(v)` (around line 22), which turns datetimes into ISO strings, content into plain text, and drops functions.
- `serial.typ` imports `pure.typ` and `idea.typ` (`rg -n '^#import' core/0.2.1/src/serial.typ`). `kind.typ` imports none of `idea.typ`, `data.typ` or `serial.typ`, so `serial.typ` may import `IDEA-SCHEMA-ID` from it without a cycle.
- `#let ideas(tagged: none, match: "any", filter: none, sort: auto, index: none, values: false, body: true)` is in `core/0.2.1/src/data.typ` (around line 306). It must be called inside `context`; `values: true` rows carry `tags-dict`, and (after the precondition bird) `kinds`, an array of kind ids.
- `#let _date-to-json(d)` (`core/0.2.1/src/serial.typ`, around line 12) writes a date-only datetime as `YYYY-MM-DD` and one with a time as `YYYY-MM-DDTHH:MM:SSZ`.
- RFC 8984: `LocalDateTime` is `YYYY-MM-DDTHH:MM:SS` with no zone; `UTCDateTime` is the same with a trailing `Z`. A Typst datetime made from a date alone has `hour() == none`.
- Nothing named `jscal` exists anywhere in the repo yet (`rg -n jscal core timeline todos meetings` prints nothing).
- Docs: `core/0.2.1/readme.md` has `## Serialization` (around line 37) and `## Atom feeds` (around line 68).

## Steps

1. In `serial.typ`, make `idea-to-json` pass `data` through `_json-value` (for `none` too: `_json-value(none)` returns `none`). Add `kinds: row.at("kinds", default: ())` to `idea-to-json`'s output, and add `"kinds"` to `_idea-json-keys` (`rg -nF '#let _idea-json-keys' core/0.2.1/src`). In `idea-from-json`, accept `kinds` and ignore it when minting: a kind is a Typst value the caller passes as `kind:`, and a URI cannot be turned back into one. Then add `#let idea-event(row)`, which returns `("$schema": IDEA-SCHEMA-ID, ..idea-to-json(row))`, with `IDEA-SCHEMA-ID` imported from `kind.typ`. Make `_date-to-json` write a datetime that has a time as FLOATING time, `YYYY-MM-DDTHH:MM:SS` with no `Z` (decided: a Typst datetime has no zone, so `Z` would claim UTC falsely; a zone, where one matters, travels as its own key), and update its existing tests (`rg -n 'Z"' core/0.2.1/test/units.typ`). Also add `#let jscal-zone(z)` to `jscal.typ` (step 3): `none` -> `none`, `"AoE"` -> `"Etc/GMT+12"`, any other string unchanged; every converter maps a rookery `zone` to JSCalendar's `timeZone` through it.
2. Create `core/0.2.1/src/wire.typ` (header comment; imports `data.typ`, `serial.typ` and `kind.typ`) with:
   - `#let events(kind: none, as: "rookery", ..args)`, which forwards `..args` to `ideas(values: true, ..args)`, keeps rows whose `kinds` contains `kind.id` when `kind` is given, and maps them. With `as: "rookery"` each row becomes `idea-event(row)`. With `as: "standard"`, `kind` must be given and `kind.standard` must be a function, and each row becomes `kind.standard(row)`. Assert both with messages naming `@rookery/core: events`. Assert `as` is one of the two strings. A comment says it must run inside `context`.
3. Create `core/0.2.1/src/jscal.typ` (header comment; pure, imports nothing from core) with `#let jscal-local(dt)`, returning `(value: "YYYY-MM-DDTHH:MM:SS", date-only: <bool>)` (a date-only datetime becomes `T00:00:00` with `date-only: true`; build the string with `dt.display(..)` and zero-padded components), and `#let jscal-utc(dt)`, the same string plus `Z`. Every kind's JSCalendar converter (todos, meetings, events, courses) uses these two; nothing else in rookery formats JSCalendar dates.
4. Add `#import "jscal.typ": *` and `#import "wire.typ": *` to `core/0.2.1/src/lib.typ`, after the `kind.typ` import.
5. Tests in `core/0.2.1/test/units.typ`, near the banner `// ---- _date-to-json / idea-to-json` (`rg -nF 'idea-to-json((id: "idea:x"' core/0.2.1/test`): `idea-event` of any row has `"$schema"` equal to `IDEA-SCHEMA-ID`, and carries `kinds: ("x#/$defs/y",)` for a row with those kinds and `kinds: ()` for a row without; `idea-to-json` turns a datetime inside `data` into a string; `jscal-local(datetime(year: 2027, month: 3, day: 4))` is `(value: "2027-03-04T00:00:00", date-only: true)`, `jscal-local` of 2027-03-04 09:05:00 is `(value: "2027-03-04T09:05:00", date-only: false)`, and `jscal-utc` of the latter ends in `Z`; inside `context`, `events(kind: <the test kind from the earlier bird's tests>)` returns exactly the notes minted with that kind, and `events(kind: K, as: "standard")` with `K.standard = row => (x: row.name)` returns `((x: <name>),)`.
6. Docs in `core/0.2.1/readme.md`: under `## Serialization`, document `idea-event` and `events(..)` as the JSON form a static API or other consumer reads, and `jscal-local`/`jscal-utc` in one sentence.

## Non-goals

- Do not write files during a build (no `asset(..)`). A static JSON API export is a separate, existing bird, "Static JSON API export", which will call `idea-event`.
- Do not touch `.marrow.typ` or the `<feeds:item>` beacon; feeds are the bird "Core idea source for feeds".
- Do not change `@rheo/feeds`; it lives in another repository.
- Do not change `core/0.2.1/schema.json` (the earlier bird added `kinds`).

## Touches

Touches: core/0.2.1/src/serial.typ, core/0.2.1/src/wire.typ, core/0.2.1/src/jscal.typ, core/0.2.1/src/lib.typ, core/0.2.1/test/units.typ, core/0.2.1/readme.md

## Verify

1. `cd core/0.2.1 && just test` succeeds and prints "units OK".
2. `cd core/0.2.1 && bash test/panics.sh` exits 0.
3. `cd courses/0.1.0 && just test` succeeds.