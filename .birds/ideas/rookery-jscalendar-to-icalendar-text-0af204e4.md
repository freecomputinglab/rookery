---
id: rookery-jscalendar-to-icalendar-text-0af204e4
short-id: 0a
title: JSCalendar to iCalendar text
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-core-idea-events-on-the-wire-7522a279
closed: false
---
## Goal

Core lowers JSCalendar objects (the `standard` output of the todo, cfp and meeting kinds) to iCalendar text, RFC 5545. That is the format calendar applications subscribe to, so these kinds can be followed as a calendar as well as an Atom feed. This bird adds a pure function returning a string; publishing files is a separate bird.

Paths are relative to the project root. Edit `core/0.2.1` in place. Read `CLAUDE.md` "Comment style" first. Precondition: the bird "Core idea events on the wire" has landed (`rg -nF '#let events(' core/0.2.1/src` hits).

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


## Facts

- The input objects (produced by todos' `todo-to-jscalendar` and meetings' `meeting-to-jscalendar`) use: `@type` (`Task` or `Event`), `uid`, `title`, `start`, `due` (LocalDateTime `YYYY-MM-DDTHH:MM:SS`), `showWithoutTime`, `priority` (0-9), `progress`, `keywords` (an object of name -> true), `participants` (an object of id -> `(name:, roles:)`), `created` (UTCDateTime), and vendor keys `fcl.ohrg.org:*`.
- RFC 5545: lines end in CRLF and are folded at 75 octets (continuation lines begin with one space). In TEXT values, `\`, `;`, `,` and newline are escaped as `\\`, `\;`, `\,` and `\n`. A date-only value is written `DTSTART;VALUE=DATE:20270304`; a floating date-time is `DTSTART:20270304T093000`; UTC is `CREATED:20270304T093000Z`. `VCALENDAR` requires `VERSION:2.0` and `PRODID`. `VTODO` and `VEVENT` require `UID` and `DTSTAMP`.
- The JSCalendar -> iCalendar mapping (RFC 8984 is the reverse of this): title -> `SUMMARY`; start -> `DTSTART`; due -> `DUE`; priority -> `PRIORITY`; progress -> `STATUS` (`needs-action` -> `NEEDS-ACTION`, `in-process` -> `IN-PROCESS`, `completed` -> `COMPLETED`, `cancelled` -> `CANCELLED`); keywords -> one `CATEGORIES` line, comma-joined; a participant -> `ATTENDEE;CN=<name>:urn:rookery:<id>`; created -> `CREATED`; `fcl.ohrg.org:href` -> `URL`. Other vendor keys become `X-FCL-<UPPER-NAME>` properties.

## Steps

1. Create `core/0.2.1/src/ics.typ` (header comment; pure, no imports from `data.typ` or `idea.typ`) with `#let jscalendar-ics(objects, prodid: "-//fcl.ohrg.org//rookery//EN", stamp: none)`. It returns one VCALENDAR string containing a VTODO per `Task` and a VEVENT per `Event`, skipping `none` entries and panicking on another `@type` (the message names `@rookery/core: jscalendar-ics`). `stamp` is a datetime used for every `DTSTAMP`; assert that it is given, because Typst has no clock, and say so in the message.
2. Export it from `core/0.2.1/src/lib.typ`.
3. Tests in `core/0.2.1/test/units.typ`: a Task with a date-only `due` produces `DUE;VALUE=DATE:20270304`; a title containing `,` is escaped; a line longer than 75 octets is folded; the output starts `BEGIN:VCALENDAR\r\n` and ends `END:VCALENDAR\r\n`.
4. Document it in `core/0.2.1/readme.md` next to `events(..)`: `jscalendar-ics(events(kind: TODO-KIND, as: "standard"), stamp: ..)`.

## Non-goals

- No file output, no `asset(..)`, no `syndicate` option.
- No `RRULE`, `DURATION` or time zones (the `@rookery/events` birds handle recurrence).

## Touches

Touches: core/0.2.1/src/ics.typ, core/0.2.1/src/lib.typ, core/0.2.1/test/units.typ, core/0.2.1/readme.md

## Verify

1. `cd core/0.2.1 && just test` succeeds and prints "units OK".
2. `cd core/0.2.1 && bash test/panics.sh` exits 0.