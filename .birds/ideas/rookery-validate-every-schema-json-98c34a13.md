---
id: rookery-validate-every-schema-json-98c34a13
short-id: '98'
title: Validate every schema.json
created-at: 2026-12-24T09:52:22+01:00
priority: 3
labels:
- feat-idea-kinds
deps:
- blocked-by:rookery-courses-adopt-the-kind-contract-d8c86740
closed: true
closed-at: 2026-12-24T10:41:33+01:00
---
## Goal

One command, `just validate-schemas` at the project root, checks every package's `schema.json`, and every JSON instance a package ships or emits, against the kind contract. It replaces the courses-only `validate-schema` recipe, so the per-package birds in this batch (timeline, todos, bibtex, cfps, and the events package) only have to add a `schema.json` and a test file to be covered.

Paths are relative to the project root. Precondition: the bird "Courses adopt the kind contract" has landed. Check that `courses/0.1.0/schema.json` and `core/0.2.1/schema.json` exist, and that `rg -nF '#let events(' core/0.2.1/src` gives one hit. If not, stop and report. `@rookery/*` must resolve to this checkout through the package cache: run `just link-cache` at the root first.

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

## Facts (checked at filing)

- `courses/0.1.0/test/validate.py` is the working pattern to generalize. It loads a base and a kind schema, registers the base in a `referencing.Registry` under its `$id` (so `$ref` by https URI resolves offline), and validates instances with `Draft202012Validator`, printing `valid    <path>` or `invalid  <path>` plus indented errors. It exits 1 on any failure.
- `courses/0.1.0/Justfile`'s `validate-schema:` runs it under `nix shell --impure --expr 'with import <nixpkgs> {}; python3.withPackages (p: [p.jsonschema p.referencing])' -c python3 ...`. This machine is NixOS; install nothing globally, and use that exact `nix shell` expression.
- `scripts/versions.py` already has `packages()` (name -> sorted versions present) and `newest(pkgs, pkg)` (`rg -n '^def (packages|newest)' scripts/versions.py`, two hits). Import them (`sys.path.insert(0, <scripts dir>)` then `from versions import packages, newest`) rather than re-deriving the newest directory. `courses/import` has no `typst.toml`, so it is not a package.
- `typst query <INPUT> <SELECTOR> --field <FIELD> --one --root <DIR> --features html --target html` exists (read `typst query --help` before use). Core's own tests compile with `--features html --root .` from inside the package directory, and a test file imports the package itself as `#import "/src/lib.typ": *`.
- Core's `events(..)` (in `core/0.2.1/src/wire.typ`) must be called inside `context` and returns an array of event dictionaries, each with a `"$schema"`.
- The root `Justfile` has recipes `build:`, `check-versions:`, `browser:` and `link-cache:` (`rg -n '^[a-z-]+:' Justfile`).

## Steps

1. Create `scripts/validate_schemas.py` (header comment; reads no network). For the NEWEST version directory of every package:
   a. If `<pkg>/<ver>/schema.json` exists, load it. Check it with `Draft202012Validator.check_schema`. Check that `$id == f"https://tangled.org/fcl.ohrg.org/rookery/{pkg}/{ver}/schema.json"`. For every entry `name -> spec` in `schema.get("x-rookery", {}).get("kinds", {})`, check that `spec["tag"]` is a string and that `schema["$defs"][name]` exists; if `spec` has `standard`, check that it has string `name` and `uri`. Register the schema in one shared `Registry` under its `$id`.
   b. Collect instances: every `<pkg>/<ver>/test/fixtures/*.json`, plus, if `<pkg>/<ver>/test/events.typ` exists, the array returned by `typst query --features html --target html --root <pkg>/<ver> <pkg>/<ver>/test/events.typ "<rookery-events>" --field value --one`.
   c. Validate each instance against `{"allOf": [{"$ref": instance["$schema"]}] + [{"$ref": k} for k in instance.get("kinds", [])]}` using the shared registry. This is how kinds compose: every idea is a core idea, plus whatever each of its kinds requires of its tags. An instance without `$schema`, or whose `$schema` or any kind URI (fragment stripped) is not a registered `$id`, is a failure.
   d. Any positional arguments are extra instance paths: a `.json` file, or a directory whose `*.json` files (recursively) are each one instance. Validate them exactly as in c. This is how a real site's export (`rookery/api/ideas/*.json`, written by core's `export: true`) is checked against the newest schemas. Make the root recipe forward them: `validate-schemas *paths:`.
   Print one line per schema and per instance in the existing script's format, and exit 1 if anything failed.
2. Create `core/0.2.1/test/events.typ`: import `/src/lib.typ`, mint two plain notes with `#idea`, then `#context [#metadata(events()) <rookery-events>]`.
3. Create `courses/0.1.0/test/events.typ`: import `/src/lib.typ` and mint one course from `json("/test/fixtures/sample.json")` the way `courses/0.1.0/test/units.typ` does (read its first 40 lines for the pattern), then emit `#context [#metadata(events()) <rookery-events>]`. `events` comes from `@rookery/core:0.2.1`.
4. Add a root `Justfile` recipe `validate-schemas *paths:` with a comment ("needs nix on first run; not part of any test recipe"), running the script under the `nix shell` expression above.
5. Delete `courses/0.1.0/test/validate.py` and the `validate-schema` recipe (and its comment) from `courses/0.1.0/Justfile`. Point the line in `courses/0.1.0/readme.md` that mentions validation at `just validate-schemas` at the root.
6. Add one line to the root `CLAUDE.md` section `## Kinds: one schema.json per package`: `just validate-schemas` checks every newest `schema.json`, `test/fixtures/*.json` and `test/events.typ`.

## Non-goals

- Do not add the script to `just check-versions`, `just build` or any `test` recipe.
- Do not add schemas for other packages.
- Do not validate standard-converter output (JSCalendar has no official JSON Schema).

## Touches

Touches: scripts/validate_schemas.py, Justfile, CLAUDE.md, core/0.2.1/test/events.typ, courses/0.1.0/test/events.typ, courses/0.1.0/test/validate.py, courses/0.1.0/Justfile, courses/0.1.0/readme.md

## Verify

1. `just validate-schemas` at the root exits 0 and prints `valid` lines for `core/0.2.1/schema.json`, `courses/0.1.0/schema.json`, `courses/0.1.0/test/fixtures/sample.json`, and at least one event from each of the two `test/events.typ` files.
2. Copy `courses/0.1.0/test/fixtures/sample.json` to `courses/0.1.0/test/fixtures/zz-bad.json`, add `"bogus": 1` at its top level, and run `just validate-schemas`: it exits 1 and names `zz-bad.json`. Delete `zz-bad.json` afterwards.
3. `cd courses/0.1.0 && just test` succeeds.
4. `just validate-schemas courses/0.1.0/test/fixtures` exits 0 and prints `sample.json` twice (once from the package walk, once from the argument).