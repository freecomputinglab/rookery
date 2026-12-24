---
id: rookery-example-per-kind-feeds-71772a31
short-id: '71'
title: Example per-kind feeds
created-at: 2026-12-24T09:52:22+01:00
priority: 1
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-courses-unpack-record-into-tags-09100a4a
- blocked-by:rookery-todos-kind-d884c820
- blocked-by:rookery-meetings-kind-1b5196a1
- blocked-by:rookery-bibtex-kind-and-citation-tags-a09b780e
- blocked-by:rookery-cfps-kinds-f19db50e
- blocked-by:rookery-example-site-advertises-course-section-9c8128d2
- blocked-by:rookery-example-site-uses-feeds-0-1-1-fe2299de
closed: false
---
## Goal

The example site advertises one Atom feed per kind (todos, meetings, citations, cfps, courses), selected with core's `kind-filter` rather than a tag-name test. This shows that a package's schema determines how its ideas are subscribed to.

Paths are relative to the project root. Read `CLAUDE.md` "Comment style" first. The example resolves `@rookery/*` from this checkout (`example/rheo.toml`: `[packages.rookery]` `path = ".."`), so edits in this flight are what it compiles. Preconditions: the birds "Example site uses feeds 0.1.1" and "Example site advertises course section feeds" have landed, and so have the kind birds for courses, todos, meetings, bibtex and cfps. Check that `rg -n 'TODO-KIND|MEETING-KIND|CITATION-KIND|CFP-KIND|COURSE-KIND' --glob '*/src/kind.typ' .` finds all five. If any is missing, stop and report.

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


## Facts (anchors run at filing; the two precondition birds may have moved lines)

- `example/content/index.typ` configures feeds in `#configure(feeds: (` (`rg -nF '#configure(feeds: (' example/content`). One feed today is `path: "tags/meeting.xml"`, with `sources: (items(filter: it => "meeting" in it.at("categories", default: ())),)`.
- `example/content/_lib/rookery.typ` is the one place the example names rookery versions. It imports core, timeline and todos with `*`, and names specific symbols from bibtex, meetings, cfps and courses (`rg -nF '@rookery/courses:0.1.0' example/content/_lib`).
- Build: `cd example && just build` (`rheo compile . --html`).

## Steps

1. In `example/content/_lib/rookery.typ`, add `MEETING-KIND`, `CITATION-KIND`, `CFP-KIND` and `COURSE-KIND` to the symbol lists of their imports (todos' `TODO-KIND` already arrives through `*`).
2. In `index.typ`, import `kind-filter` from `@rookery/core:0.2.1` and the kind constants from `_lib/rookery.typ` (follow how other `content/` files import from `_lib`). Replace the meeting feed's filter with `items(filter: kind-filter(MEETING-KIND))`, keeping its path. Add feeds `kinds/todo.xml`, `kinds/citation.xml`, `kinds/cfp.xml` and `kinds/course.xml`, titled like the existing ones.
3. Add one sentence to `example/readme.md` saying that each kind has its own feed.

## Non-goals

- Do not remove the per-course-section feeds the precondition bird added.
- Do not edit any package.

## Touches

Touches: example/content/index.typ, example/content/_lib/rookery.typ, example/readme.md

## Verify

1. `cd example && just build` succeeds.
2. `example/build/html/kinds/todo.xml` (or wherever the existing `feed.xml` lands; find it with `fd -HI 'feed.xml' example/build`) exists and contains at least one `<entry>`.
3. The meetings feed still contains every meeting entry it had before.