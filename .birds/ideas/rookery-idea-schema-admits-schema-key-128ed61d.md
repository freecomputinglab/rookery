---
id: rookery-idea-schema-admits-schema-key-128ed61d
short-id: '128'
title: Idea schema admits $schema key
created-at: 2026-12-23T17:49:27+01:00
priority: 3
labels:
- feat-idea-serial
- austringer
deps: []
closed: true
closed-at: 2026-12-23T17:50:09+01:00
---
## Goal

A JSON idea file carrying a top-level `"$schema"` key validates against `core/0.2.1/schema/idea.schema.json`, and against any kind schema that extends it with `allOf` + `$ref` (e.g. `courses/0.1.0/schema/course.schema.json`). Today the core schema has top-level `"additionalProperties": false` and no `$schema` in `properties`, so a strict validator rejects every course file. `idea-from-json` already accepts `$schema` (it is in `_idea-json-keys`, `rg -n '_idea-json-keys' core/0.2.1/src/serial.typ`); the schema must agree with it.

Also: `idea-from-json(d, mint: idea, body: auto, ..args)` forwards positional arguments in `args` to `idea`, where a stray trailing content block trips an assert about `#idea(<x>, [T])[body]` that does not name `idea-from-json`. Kind wrappers (e.g. `courses`'s `course(..)`) pass the owner's prose as `body:`.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`; edit `core/0.2.1` only. Read `CLAUDE.md` "Comment style".

## Steps

1. In `core/0.2.1/schema/idea.schema.json`, add `"$schema": {"type": "string"}` to the top-level `properties`. Keep `additionalProperties: false` (the core file alone stays strict).
2. Check whether `courses/0.1.0/schema/course.schema.json` still validates a course file under 2020-12 semantics: with `allOf`, core's `additionalProperties: false` evaluates only core's own `properties`, so any key the course schema adds at top level would be rejected. Courses adds keys only under `data` (which core lists), so step 1 should be enough; confirm by reading the course schema. If courses adds a top-level key, report it and do not edit courses.
3. In `core/0.2.1/src/serial.typ`'s `idea-from-json`, assert `args.pos().len() == 0` with a message naming `@rookery/core: idea-from-json` and saying to pass prose as `body:`.
4. Add a panic case for step 3 to `core/0.2.1/test/panics.sh` in the pattern its existing cases use (one fixture file per case, e.g. `test/panic-from-json-positional.typ`).
5. Validate both example files with a schema validator from nixpkgs, without installing anything globally: `nix shell nixpkgs#check-jsonschema -c check-jsonschema --help` first to read its interface, then validate `courses/0.1.0/test/fixtures/sample.json` against the course schema, providing the core schema locally so the `$ref` resolves offline (read the tool's help for how; if it cannot resolve a `$ref` by `$id` offline, use `nix shell nixpkgs#python3Packages.jsonschema -c python3 -I -c '...'` with a `referencing.Registry` instead).

## Touches

Touches: core/0.2.1/schema/idea.schema.json, core/0.2.1/src/serial.typ, core/0.2.1/test/panics.sh, core/0.2.1/test/panic-from-json-positional.typ

## Done when

Step 5's validation of `sample.json` succeeds; `cd core/0.2.1 && just test` prints "units OK"; `cd core/0.2.1 && bash test/panics.sh` exits 0; `cd courses/0.1.0 && just test` passes.