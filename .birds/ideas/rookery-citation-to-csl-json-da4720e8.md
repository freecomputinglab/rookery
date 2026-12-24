---
id: rookery-citation-to-csl-json-da4720e8
short-id: da4
title: Citation to CSL-JSON
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-bibtex-kind-and-citation-tags-a09b780e
closed: true
closed-at: 2026-12-24T10:45:20+01:00
---
## Goal

A citation converts to CSL-JSON, the open citation data format read by citeproc, Pandoc and Zotero. `CITATION-KIND` gets that converter as its `standard`, so `events(kind: CITATION-KIND, format: "standard")` is a CSL-JSON bibliography.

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


Further precondition: the bird "Bibtex kind and citation tags" has landed (`rg -nF 'CITATION-KIND' bibtex/0.2.1/src` hits).

## Facts

- A citation row's `tags-dict` carries `citation-key`, `citation-type` and, when present, `citation-author`, `citation-editor`, `citation-year`, `citation-container`, `citation-publisher`, `citation-volume`, `citation-pages`, `citation-doi` and `citation-url`, all raw BibTeX strings.
- CSL-JSON item: `id` (string), `type`, `title`, `author` and `editor` (arrays of `{"family": .., "given": ..}`, or `{"literal": ..}`), `issued` (`{"date-parts": [[year]]}`), `container-title`, `publisher`, `volume`, `page`, `DOI` and `URL` (upper-case keys).
- BibTeX names are separated by ` and `; each is `Family, Given` or `Given Family`; a name wrapped in braces is a literal.

## Steps

1. Create `bibtex/0.2.1/src/standard.typ` with `#let citation-to-csl(row)` mapping the tags to CSL-JSON keys, with `id` from `citation-key` and `title` the plain text of `row.title`. Map `citation-type` with this table, defaulting to `document`: article -> article-journal, book -> book, inproceedings and conference -> paper-conference, incollection and inbook -> chapter, phdthesis and mastersthesis -> thesis, techreport -> report, online -> webpage, unpublished -> manuscript, misc -> document. Parse names as described above. `issued` only when `citation-year` is all digits, else `{"literal": <year>}`. Omit keys whose tag is absent.
2. Pass `standard: citation-to-csl` in `src/kind.typ`, and export the function.
3. Tests in `bibtex/0.2.1/test/units.typ`: an article with `author = {Lind, Anna and Bo Chen}` and `year = {2023}` gives `type: "article-journal"`, `author: ((family: "Lind", given: "Anna"), (family: "Chen", given: "Bo"))` and `issued: ("date-parts": ((2023,),))`; a braced name becomes a `literal`.
4. Document the mapping in `bibtex/0.2.1/readme.md`.

## Non-goals

- No LaTeX accent decoding beyond what the parser already does.
- Do not change the citation tags.

## Touches

Touches: bibtex/0.2.1/src/standard.typ, bibtex/0.2.1/src/kind.typ, bibtex/0.2.1/src/lib.typ, bibtex/0.2.1/test/units.typ, bibtex/0.2.1/readme.md

## Verify

1. `cd bibtex/0.2.1 && just test` succeeds.
2. `just validate-schemas` exits 0.