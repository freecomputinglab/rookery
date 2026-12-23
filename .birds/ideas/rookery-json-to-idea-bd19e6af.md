---
id: rookery-json-to-idea-bd19e6af
short-id: bd19
title: JSON to idea
created-at: 2026-12-23T15:10:16+01:00
priority: 3
labels:
- feat-idea-serial
deps:
- blocked-by:rookery-idea-to-json-schema-fa3a5846
closed: true
closed-at: 2026-12-23T17:45:46+01:00
---
## Goal

Complete core's JSON mapping for ideas: turn a JSON dictionary that matches `core/0.2.1/schema/idea.schema.json` back into a minted `#idea`. A previous bird added the schema, `idea-to-json(row)`, and the `data:` parameter on `#idea`. This one adds `idea-from-json(..)` and a date parser. Kind packages (e.g. a future `@rookery/courses`) load importer-written JSON with Typst's `json("file.json")` and mint through this function.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`; all edits in `core/0.2.1`. Precondition: `core/0.2.1/src/serial.typ` exists and defines `idea-to-json` (`rg -nF '#let idea-to-json(' core/0.2.1/src`, one hit). If not, stop and report.

Facts:

- Typst's `json()` decoder returns strings for dates; Typst has NO built-in datetime-from-string parser, and nothing in this repo parses one (checked: no `parse` helper in `core` or `timeline`).
- `#idea` takes the note name as first positional arg, `tags:` accepts a dictionary (`(todo: ..)` form) as well as an array, and a plain tag's value is `none`.
- JSON `null` decodes to Typst `none`.

## Steps

1. In `core/0.2.1/src/serial.typ` add `_date-from-json(s)`:
   - `none` → `none`.
   - `"YYYY-MM-DD"` → `datetime(year:, month:, day:)`.
   - `"YYYY-MM-DDTHH:MM:SSZ"` and `"YYYY-MM-DDTHH:MM:SS+00:00"` → full datetime (seconds may carry a fraction `.123`; drop it). Any other offset than `Z`/`+00:00`: panic with a message naming `@rookery/core` and the string — do not silently shift time zones.
   - Anything else: panic with a message naming `@rookery/core` and the string.
   Use `regex(..)` + `str.match` and `int(..)`.
2. Add `idea-from-json(d, mint: idea, body: auto, ..args)`:
   - Assert `d` is a dictionary with a string `name`; message names `@rookery/core`.
   - Assert no key outside the schema's top-level set (`$schema`, `name`, `title`, `tags`, `created`, `from`, `descends`, `href`, `body`, `data`); message names the offending key. `href` is accepted and ignored (rookery derives hrefs).
   - Call `mint(d.name, title: <d.title or none>, tags: d.at("tags", default: (:)), created: _date-from-json(d.at("created", default: none)), from: d.at("from", default: ()), descends: d.at("descends", default: ()), data: d.at("data", default: none), ..args)` with the body: if `body` is content, use it; if `body == auto`, use `eval(d.body, mode: "markup")` when `d.body` is a string, else `[]`.
   - `mint` lets a kind package pass its own minting function (e.g. one wrapped by `@rookery/timeline`'s `dated`) instead of core's `idea`.
   - Export `idea-from-json` from `core/0.2.1/src/lib.typ`.
3. Append to `core/0.2.1/test/units.typ`: three `_date-from-json` cases (date, `Z` datetime, fractional seconds) and one round-trip: mint a note via `idea-from-json((name: "serial-rt", title: "RT", tags: (a: none, b: 2), created: "2026-03-04", data: (k: 1)))`, then in `#context` find its row in `ideas(values: true)` and assert `idea-to-json(row)` has the same `name`, `title`, `tags`, `created` and `data`. Look at how existing tests in `units.typ` mint a note and read it back in `#context` (`rg -n '#context' core/0.2.1/test/units.typ | head`) and copy that shape.
4. Add a panic case for a bad date to `core/0.2.1/test/panics.sh` following the existing cases in that script (read it first; it compiles small files expected to fail and greps the message).
5. Extend the readme "Serialization" section with `idea-from-json` and the `mint:` hook, showing `#idea-from-json(json("notes/x.json"))` (the `json()` call must be in the project's own file: a package cannot read project files).

## Non-goals

- Do not add date parsing to `timeline`.
- No new output asset during a rheo build.
- Do not touch `core/0.2.0`.

## Verify

```
cd core/0.2.1 && just test
cd core/0.2.1/demo/rheo && just check
```

(both from the repo root) exit 0, and the new round-trip and panic assertions are part of what ran (they are in `units.typ`/`panics.sh`, which `just test` runs). `just check-versions` from the root exits 0.

Touches: core/0.2.1/src/serial.typ, core/0.2.1/src/lib.typ, core/0.2.1/test/units.typ, core/0.2.1/test/panics.sh, core/0.2.1/readme.md