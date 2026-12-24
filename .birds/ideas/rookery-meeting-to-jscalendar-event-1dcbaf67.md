---
id: rookery-meeting-to-jscalendar-event-1dcbaf67
short-id: 1dc
title: Meeting to JSCalendar Event
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-meetings-kind-1b5196a1
- blocked-by:rookery-todo-to-jscalendar-task-0422d6d7
closed: false
---
## Goal

A meeting converts to the open standard for events: a JSCalendar `Event` (RFC 8984 §2.1). `MEETING-KIND` gets that converter as its `standard`, so `events(kind: MEETING-KIND, as: "standard")` returns objects a calendar tool can read.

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
- **The wire** (core). `idea-event(row)` is `idea-to-json(row)` plus `"$schema": <core's $id>` and `"kinds": row.kinds`. `events(kind: none, as: "rookery", ..)` returns a plain array of those, optionally only ideas having `kind`; with `as: "standard"` it returns that kind's `standard` converter output instead. The `<feeds:item>` beacon carries `kinds`, and `kind-filter(K, where: none)` is the predicate a project passes to `@rheo/feeds`'s `items(filter:)`.
- **Open standards where one exists.** A kind maps to an existing open standard through its `standard` converter, never by renaming its tags; the tags stay the rookery-native, filterable form. The standards chosen are: todo (and so cfp) to JSCalendar `Task` (RFC 8984, the JSON form of iCalendar VTODO); meeting to JSCalendar `Event`; citation to CSL-JSON. Course waits for the `@rookery/events` package (birds labelled `feat-events`), which also picks JSCalendar. Rookery-only facts in a JSCalendar object go under the vendor prefix `fcl.ohrg.org:<name>`, as RFC 8984 §3.3 names an extension.


Further preconditions: the birds "Meetings kind" and "Todo to JSCalendar Task" have landed (`rg -nF 'MEETING-KIND' meetings/0.2.1/src` and `rg -nF '#let jscal-local(' timeline/0.2.1/src` each hit).

## Facts (anchors run at filing)

- RFC 8984 `Event`: `@type: "Event"`, `uid` and `start` (LocalDateTime `YYYY-MM-DDTHH:MM:SS`) are mandatory; also `title`, `duration` (ISO 8601 such as `PT1H`, default `PT0S`), `showWithoutTime` (boolean), `participants` (an object id -> `{"@type": "Participant", "name": .., "roles": {"attendee": true}}`), `keywords` (string -> `true`), `created` (UTCDateTime). Vendor properties are `fcl.ohrg.org:<name>`.
- `#let occurred-of(tags) = tl.stage-date(tags, OCCURRED-STAGE)` in `meetings/0.2.1/src/lib.typ` returns the meeting's date or `none`. `meeting-with` is an array of idea names. timeline's `jscal-local(dt)` returns `(value:, date-only:)`, and `jscal-utc(dt)` returns a string.
- A row from `ideas(values: true)` carries `name`, `title`, `href`, `created` and `tags-dict`.

## Steps

1. Create `meetings/0.2.1/src/standard.typ` with `#let meeting-to-jscalendar(row)`:
   - `"@type": "Event"`, `uid: row.name`, and `title` (plain text of the title, else the name).
   - `start` from `occurred-of(row.tags-dict)`, else from `row.created`. If both are `none`, return `none`: an Event without a start is not valid. `showWithoutTime: true` when the date is date-only.
   - `participants`: one entry per `meeting-with` name, keyed by that name, as `(("@type"): "Participant", name: <name>, roles: (attendee: true))`.
   - `keywords` from the tag names, `created` via `jscal-utc`, and `"fcl.ohrg.org:href"`.
2. Pass `standard: meeting-to-jscalendar` in `src/kind.typ`, and export the function from `src/lib.typ`.
3. `events(as: "standard")` maps every row, so a `none` would land in its output. Make `meeting-to-jscalendar` never return `none` for a row that has the `meeting` tag: `#meeting` always has `created` or `on:` (check by reading `resolved-created` in `src/lib.typ`). If that turns out not to hold, stop and report rather than emit invalid objects.
4. Tests in `meetings/0.2.1/test/units.typ`: a meeting `on:` 2027-01-12 with two people gives `start: "2027-01-12T00:00:00"`, `showWithoutTime: true`, and two participants.
5. Document the mapping in `meetings/0.2.1/readme.md`.

## Non-goals

- No `duration`, location or recurrence (that is `@rookery/events`' job, birds labelled `feat-events`).
- No `.ics` output.

## Touches

Touches: meetings/0.2.1/src/standard.typ, meetings/0.2.1/src/kind.typ, meetings/0.2.1/src/lib.typ, meetings/0.2.1/test/units.typ, meetings/0.2.1/readme.md

## Verify

1. `cd meetings/0.2.1 && just test` succeeds.
2. `just validate-schemas` exits 0.