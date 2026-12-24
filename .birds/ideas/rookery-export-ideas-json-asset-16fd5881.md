---
id: rookery-export-ideas-json-asset-16fd5881
short-id: '16'
title: Static JSON API export
created-at: 2026-12-23T15:10:16+01:00
priority: 2
labels:
- feat-tui
deps:
- blocked-by:rookery-json-to-idea-bd19e6af
- blocked-by:rookery-core-idea-events-on-the-wire-7522a279
- blocked-by:rookery-jscalendar-to-icalendar-text-0af204e4
closed: false
---
## Goal

Have a rheo build of a rookery project publish its ideas as a small, read-only JSON API made of static files under `rookery/api/`. It is shaped so that a client can work incrementally: list summaries first, fetch one full idea when it is opened, fetch one tag's ideas. A static host (Netlify) serves it as-is. A separate `rookery-server` (a later bird, `tools/server`) serves the SAME paths and adds a search endpoint. This bird also writes down that contract, which the server and the `rookery-tui` client both implement.

Why files from the build: plain `typst query` cannot resolve `@rookery/*` packages (checked: `error: package not found (searched for @rookery/core:0.2.0)`, since it does not read `rheo.toml`'s `[packages.rookery]`), and rheo has no query subcommand. The build is the only place the ideas exist as data.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`; edits in `core/0.2.1`. Preconditions: `idea-event` exists (`rg -nF '#let idea-event(' core/0.2.1/src`, one hit) and `syndicate:` accepts a dictionary (`rg -nF '_syndicate-on' core/0.2.1/src`). If either is missing, stop and report.

Facts:

- Prior art for writing JSON during a build: `search/0.2.1/.marrow.typ` calls `asset(_index-asset-path, json.encode(final-rows, pretty: false))` (`rg -nF --hidden 'asset(_index-asset-path' search/0.2.1`, one hit). `asset(path, bytes)` is a rheo builtin available in `.marrow.typ`, and may be called many times. Core's `.marrow.typ` already mints one HTML page per note, so one JSON file per note is the same order of work.
- Opt-in flags on `#let rookery(` live in `core/0.2.1/src/template.typ` (`syndicate: false,`, one hit) and reach `.marrow.typ` through a `state` in `core/0.2.1/src/state.typ`: `#let _syndicate = state("rheo-idea-syndicate", false)`, then `_syndicate.update(syndicate)` in `template.typ`, then `_syndicate.final()` in `.marrow.typ`.

## The contract (API version 1)

All paths are relative to the site root. A path SEGMENT made from an idea name or tag name is encoded as follows: bytes in `[A-Za-z0-9._-]` stay as they are; every other UTF-8 byte becomes `%XX`, uppercase hex. Rust and Typst must agree; the readme states this rule.

- `rookery/api/manifest.json`: `{"api": 1, "schema": "<core idea schema $id>", "count": N, "kinds": [<every distinct kind URI among the ideas, sorted>], "capabilities": ["index", "idea", "tag"]}`. A server adds `"search"`.
- `rookery/api/index.json`: `{"api": 1, "count": N, "ideas": [Summary, ..]}`, sorted by `name`.
- `rookery/api/ideas/<name>.json`: one full idea, exactly `idea-event(row)`: core's schema (`core/0.2.1/schema.json`) plus a `kinds` array of the kinds it also conforms to. A client renders the kinds it knows and treats the rest as plain ideas; every kind constrains only its own namespaced tags, so kinds compose on one idea.
- `rookery/api/tags/<tag>.json`: `{"api": 1, "tag": "<tag>", "count": n, "ideas": [Summary, ..]}`, one file per distinct tag name.
- `Summary` = `{"name", "title", "tags": [tag names, sorted], "kinds", "created", "href"}`: the full idea minus tag values, `from`, `descends`, `body`, `data`.
- Server-only, documented here so all three parties agree: `GET rookery/api/ideas?q=<query>&limit=<n>&offset=<n>&full=<bool>` returns `{"api": 1, "total": T, "offset": o, "limit": l, "ideas": [Summary or full idea, ..]}`. `limit` defaults to 100 (max 1000), `offset` to 0, `full` to false. `q` uses the `bd watch` search grammar: plain words are case-insensitive substrings of name, title, or the JSON text of `data`; `+word` keeps ideas with a tag name starting with `word`; `!` negates either; `"a phrase"` in quotes is one word.

## Steps

1. Add `export: false` to `#let rookery(` right after `syndicate: false,`, asserted bool with a message naming `@rookery/core` and `export`. Add `#let _export = state("rookery-export", false)` beside `_syndicate`, and `_export.update(export)` beside `_syndicate.update(syndicate)`.
2. In `core/0.2.1/src/serial.typ`, add `_api-segment(s)` (the encoding rule above) and `idea-summary(full)`, which projects a full idea dictionary onto a Summary.
3. In `core/0.2.1/.marrow.typ`, import `_export`, `idea-event`, `idea-summary`, `_api-segment` (extend the long `#import "@rookery/core:0.2.1": ...` line). When `_export.final()` is true, compute `let full = ideas(values: true).map(idea-event).sorted(key: i => i.name)` once (inside `context` if needed; see how `.marrow.typ` already calls `ideas`), then `asset(..)` the manifest, the index, one `ideas/<seg>.json` per idea, and one `tags/<seg>.json` per tag. Use `json.encode(.., pretty: false)`.
4. Turn on `export: true` in core's rheo demo (`rg -nF 'rookery.with(' core/0.2.1/demo/rheo/content`) and add a numbered check to `core/0.2.1/demo/rheo/check.sh`, in its existing style. The check asserts that `manifest.json` and `index.json` parse, that `count` equals `len(ideas)`, that `ideas/<name>.json` exists for the first summary's name, and that one tag file exists. Do it with a `python3 -c` one-liner per assertion.
5. Unit assertions in `core/0.2.1/test/units.typ`: `_api-segment("a b/c") == "a%20b%2Fc"`, `_api-segment("plain-name_1.x") == "plain-name_1.x"`, `_api-segment("é") == "%C3%A9"`; `idea-summary` drops `data` and turns `tags` into sorted names.
6. Readme section "JSON API" in `core/0.2.1/readme.md` with the contract above verbatim (it is the reference the Rust tools cite).

## Non-goals

- No server, no Rust, no search over static files (the server bird does that).
- Do not include idea bodies (`body` stays `null`).
- Do not change `search`'s own index.

## Verify

```
cd core/0.2.1 && just test
cd core/0.2.1/demo/rheo && just check
```

(both from the repo root) exit 0, and `check.sh` prints its new API check as passing. `just check-versions` exits 0.

Touches: core/0.2.1/src/template.typ, core/0.2.1/src/state.typ, core/0.2.1/src/serial.typ, core/0.2.1/.marrow.typ, core/0.2.1/demo/rheo/, core/0.2.1/test/units.typ, core/0.2.1/readme.md