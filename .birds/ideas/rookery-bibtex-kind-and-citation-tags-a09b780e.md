---
id: rookery-bibtex-kind-and-citation-tags-a09b780e
short-id: a09
title: Bibtex kind and citation tags
created-at: 2026-12-24T09:52:22+01:00
priority: 2
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-validate-every-schema-json-98c34a13
closed: true
closed-at: 2026-12-24T10:43:39+01:00
---
## Goal

`@rookery/bibtex` gets its `schema.json` and the kind `citation` (tag `citation`). A citation note's bibliographic facts become TAGS (`citation-*`), so they travel in the note's JSON. Today they exist only in the parsed `.bib` at render time.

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

- `#let bibtex(` in `bibtex/0.2.1/src/lib.typ` takes `mint: _core-idea` and `tag: "citation"`, where `_core-idea` is core's `idea` (`rg -nF 'idea as _core-idea' bibtex/0.2.1/src`). It returns a dictionary of closures.
- `let entry = key => {` (around line 99) returns the parsed entry: a dictionary whose keys are lower-cased BibTeX field names with string values, plus `"entry-type"` (the lower-cased type, such as `article`). See `#let parse-entry(chunk)` in `src/parse.typ`.
- `let note = (key, title: auto, tags: none, display-tags: true, known: none, ..args) => mint(` (around line 134) mints with `tags: _merge-base-tags(tag, kw-tags-for(key, known: known) + _norm-tags(tags))`. The caller's `tags` win over keyword tags, and `tag` merges under both.
- A caller may pass its own `mint` (any function forwarding to core's `idea`) and its own base `tag`.
- `bibtex/0.2.1/typst.toml` declares `core = ">=0.2.0, <0.3.0"`.
- Tests: `cd bibtex/0.2.1 && just test` (`test/units.typ` imports `/src/lib.typ`).

## The tags (decided at filing)

All string-valued, each written only when the entry has the field and the caller's `tags` lack the key: `citation-key` (the key itself, always), `citation-type` (`entry-type`, always), `citation-author`, `citation-editor`, `citation-year`, `citation-container` (`journal`, else `booktitle`), `citation-publisher`, `citation-volume`, `citation-pages`, `citation-doi` and `citation-url`. Values are the raw BibTeX strings; parsing names belongs to the CSL-JSON converter bird.

## Steps

1. Create `bibtex/0.2.1/schema.json`: `$id` `https://tangled.org/fcl.ohrg.org/rookery/bibtex/0.2.1/schema.json`; `$defs/citation` constraining `tags`: `citation` `{"type": "null"}`, each tag above `{"type": "string"}`, required `["citation", "citation-key", "citation-type"]`; `"x-rookery": {"kinds": {"citation": {"tag": "citation", "standard": {"name": "CSL-JSON", "uri": "https://citeproc-js.readthedocs.io/en/latest/csl-json/markup.html"}}}}`.
2. Create `bibtex/0.2.1/src/kind.typ` with `#let CITATION-KIND = kind(json("../schema.json"), "citation")`, and export it from `src/lib.typ`.
3. In the `note` closure, build the citation tags from `entry(key)` and merge them UNDER the caller's tags (dictionary `+` with the caller on the right), alongside the keyword tags. Pass `kind: CITATION-KIND` to `mint(..)` ONLY when `tag == "citation"`, because a different base tag would fail core's kind-tag check. Note in a comment that a custom `mint` must forward `kind:` to core's `idea`.
4. Raise the core range in `bibtex/0.2.1/typst.toml` to `core = ">=0.2.1, <0.3.0"`.
5. Create `bibtex/0.2.1/test/events.typ`: mint two citations from a small inline or fixture `.bib` (an `@article` with author, year, journal and doi, and an `@inproceedings` with booktitle), then `#context [#metadata(events()) <rookery-events>]`. Look in `bibtex/0.2.1/test/` for an existing `.bib` fixture first, and reuse it if one fits.
6. In `test/units.typ`, assert that the article's row carries `citation-container` equal to its journal and `kinds == (CITATION-KIND.id,)`, and that a `bibtex(tag: "ref")` note has `kinds == ()`.
7. Add the tag table to `bibtex/0.2.1/readme.md`.

## Non-goals

- No CSL-JSON converter here (a separate bird).
- Do not change how fields render (`fields-block`).

## Touches

Touches: bibtex/0.2.1/schema.json, bibtex/0.2.1/src/kind.typ, bibtex/0.2.1/src/lib.typ, bibtex/0.2.1/typst.toml, bibtex/0.2.1/test/events.typ, bibtex/0.2.1/test/units.typ, bibtex/0.2.1/readme.md

## Verify

1. `cd bibtex/0.2.1 && just test` succeeds.
2. `just validate-schemas` exits 0 and lists `bibtex/0.2.1/schema.json` and two events from `bibtex/0.2.1/test/events.typ`.
3. `just check-versions` succeeds.