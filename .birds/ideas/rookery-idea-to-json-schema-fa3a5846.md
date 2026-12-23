---
id: rookery-idea-to-json-schema-fa3a5846
short-id: fa3
title: Idea to JSON + schema
created-at: 2026-12-23T15:10:16+01:00
priority: 3
labels:
- feat-idea-serial
deps:
- blocked-by:rookery-syndicate-updated-via-project-fn-2af049cc
- blocked-by:rookery-example-per-tag-atom-feeds-484418e9
closed: true
closed-at: 2026-12-23T17:44:48+01:00
---
## Goal

Give every rookery idea a serializable JSON form, described by a JSON Schema in core. This bird covers the outbound direction (idea → JSON) and the schema; a following bird adds JSON → idea. Kind packages (e.g. a future `@rookery/courses`) extend the same schema with their own payload, so core also gains an opaque, kind-owned `data:` field on `#idea`.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. All edits in `core/0.2.1` (cut by an earlier bird; if `core/0.2.1/typst.toml` is missing, stop and report). Read `CLAUDE.md` "Comment style" first.

Facts:

- `#let idea(level: 1, title: none, tags: (), tag: none, ..., created: none, handle: auto, from: (), descends: (), ..., ..args)` in `core/0.2.1/src/idea.typ` (`rg -nF '#let idea(level: 1' core/0.2.1/src`, one hit). The note's name is the first positional arg (`#idea("etal")[body]`).
- The registry record is built at `let rec = (` in the same file (one hit) with keys: title, label, raw, body, created, origin, links, tag-links, from, descends, tags, display. `rec.tags` is a dictionary tag-name → value; a plain tag's value is `none`.
- Rows returned by `ideas(..)` are built in `core/0.2.1/src/data.typ` (anchor `created: rec.at("created", default: none),`, one hit) and their reserved names are listed in `#let _ROW-FIELDS = (` (one hit). `ideas(values: true)` adds `tags-dict`.
- Plain text from content: `_plain(c)` in `core/0.2.1/src/pure.typ` (`rg -nF '#let _plain(c)' core/0.2.1/src`, one hit).

## Steps

1. Add a `data: none` named parameter to `#let idea(` (place it after `descends: ()`). Store it in `rec` as `data: data`. In `data.typ`, add `data: rec.at("data", default: none),` next to the `created:` line, and add `"data"` to `_ROW-FIELDS`. `data` must be `none` or a dictionary; assert that with a message naming `@rookery/core` and `data`. Also, in `core/0.2.1/src/state.typ`, `#let _syndicate-updated(cfg, rec)` (`rg -nF '_syndicate-updated(' core/0.2.1/src`) builds a row `(created: .., tags-dict: ..)` for the project's `updated` function: add `data: rec.at("data", default: none)` to that row, so a kind package can derive `updated` from its own payload.
2. Create `core/0.2.1/schema/idea.schema.json` (JSON Schema draft 2020-12, `"$id": "https://tangled.org/fcl.ohrg.org/rookery/core/0.2.1/schema/idea.schema.json"`), object with:
   - `name` (string, required): the note name, prefix stripped (row `name`).
   - `title` (string or null): plain text of the title.
   - `tags` (object, required): tag name → value; value is any JSON value, `null` for a plain tag.
   - `created` (string or null): `YYYY-MM-DD` when the datetime has no time component, else RFC 3339 `YYYY-MM-DDTHH:MM:SSZ`.
   - `from`, `descends` (arrays of strings, default `[]`): related note names.
   - `href` (string or null): the note's page link.
   - `body` (string or null): Typst markup source of the body, when known; `null` otherwise.
   - `data` (object or null): kind-owned payload; core places no constraint on it. Kinds extend with `allOf: [{"$ref": <this $id>}, {properties: {data: ...}}]`.
   - `additionalProperties: false` at the top level.
3. Create `core/0.2.1/src/serial.typ` with:
   - `_date-to-json(d)`: `none` → `none`; datetime with `d.hour() == none` → `d.display("[year]-[month]-[day]")`; otherwise `d.display("[year]-[month]-[day]T[hour]:[minute]:[second]Z")`.
   - `idea-to-json(row)`: takes ONE row from `ideas(values: true)` and returns a dictionary matching the schema. `title`: `_plain(row.title)` if it is content, the string as-is if a string, `none` if none. `tags`: `row.at("tags-dict", default: (:))` with any non-JSON value (content, datetime, function) converted — content via `_plain`, datetime via `_date-to-json`, functions dropped. `body`: `none` (the markup source is not recoverable from a row; a later bird may fill it). `href`: `row.at("href", default: none)`. `from`/`descends`: names (strip core's id prefix the same way row `name` is derived; if the row already holds names, pass them through). `data`: `row.at("data", default: none)`.
   - Export `idea-to-json` from `core/0.2.1/src/lib.typ`.
   - It must be callable inside `#context` (rows come from `ideas()`), and must return data, not content.
4. Append to `core/0.2.1/test/units.typ`: `_date-to-json(datetime(year: 2026, month: 3, day: 4)) == "2026-03-04"`; the same with `hour: 5, minute: 6, second: 7` gives `"2026-03-04T05:06:07Z"`; and one `idea-to-json` call on a hand-built row `(id: "idea:x", name: "x", title: "X", tags-dict: (a: none, b: 2), created: none, from: (), descends: (), href: "ideas/x.html", data: (k: 1))` equals the expected dictionary.
5. Short readme section "Serialization" in `core/0.2.1/readme.md`: the schema path, `idea-to-json`, the `data:` field and the `allOf` extension rule.

## Non-goals

- No JSON → idea direction (next bird).
- No new output asset/file written during a rheo build (a later bird).
- No `updated` field anywhere (core does not own `updated`; `@rookery/timeline` derives it).
- Do not touch `core/0.2.0`.

## Verify

```
cd core/0.2.1 && just test
python3 -c "import json; json.load(open('core/0.2.1/schema/idea.schema.json'))"
cd core/0.2.1/demo/rheo && just check
```

(run the python line from the repo root). All exit 0. Then `just check-versions` from the root exits 0.

Touches: core/0.2.1/src/idea.typ, core/0.2.1/src/data.typ, core/0.2.1/src/state.typ, core/0.2.1/src/serial.typ, core/0.2.1/src/lib.typ, core/0.2.1/schema/idea.schema.json, core/0.2.1/test/units.typ, core/0.2.1/readme.md