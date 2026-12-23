---
id: rookery-courses-schema-validation-recipe-eb1eebb5
short-id: eb1
title: Courses schema validation recipe
created-at: 2026-12-23T17:50:54+01:00
priority: 1
labels:
- feat-courses
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:42:34+01:00
---
## Goal

`cd courses/0.1.0 && just validate-schema` validates every course JSON fixture under `test/fixtures/` against `schema/course.schema.json`, with core's `idea.schema.json` resolving the `$ref` offline. Today only the Typst-side checks run, so a fixture can drift from the schema unnoticed.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. NixOS: nothing installed globally. Working pattern (verified): `/etc/nixos/home-manager/server/llms/examples/jsonschema-offline-ref-nix.md` — read it and copy its script and its `nix shell --impure --expr '... python3.withPackages (p: [p.jsonschema p.referencing])'` invocation.

## Steps

1. Add `courses/0.1.0/test/validate.py`, the hoard's script adapted to take the core schema, course schema and a list of instances (loop over them, print one line per file).
2. Add a `validate-schema` recipe to `courses/0.1.0/Justfile` calling it with `../../core/0.2.1/schema/idea.schema.json`, `schema/course.schema.json` and `test/fixtures/*.json`. Read the Justfile first; do NOT add it to `just test` (it needs nix and network on first run).
3. Mention the recipe in one line of `courses/0.1.0/readme.md` where the schema is described.

## Touches

Touches: courses/0.1.0/test/validate.py, courses/0.1.0/Justfile, courses/0.1.0/readme.md

## Done when

`cd courses/0.1.0 && just validate-schema` exits 0, and adding `"bogus": 1` at the top level of a copy of a fixture in `/tmp` and validating it by hand with the same command fails.