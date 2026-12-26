---
id: rookery-build-wide-switch-to-skip-the-search-476bb260
short-id: '476'
title: Build-wide switch to skip the search body pass
created-at: 2026-12-26T18:13:10+01:00
priority: 3
labels:
- feat-search-pagefind
deps: []
closed: true
closed-at: 2026-12-26T19:57:49+01:00
---
## Goal

Add a build-wide switch `--input rookery-search-body=off` to `@rookery/search`. It skips the corpus body pass entirely: no tokenizing, no term compression, and no `body` field in any index row. Two uses:
- a development loop that wants the fastest rebuild;
- a site whose full-text search comes from Pagefind, which reads the built HTML and needs none of these terms.

The default (input absent, or `on`) is unchanged.

Measured on a large real site (2,453 pages, 1,604 index rows): the body pass costs about 1.4s of a ~30s cold build. The per-modal `body-search: false` argument does NOT save it, because the shared asset index is built by `.marrow.typ` regardless of what any modal asks for. That is why this has to be a build-wide input rather than an argument.

## Background (already true in the code; anchors checked before filing)

`packages/search/0.2.3` is unreleased. Edit in place.

- **Why an input and not a parameter.** `.marrow.typ` runs once at the bundle root with fixed knobs (`let body-terms = 48`) and no access to any call site's arguments. `sys.inputs` is readable there.
- **The marrow's body pass** in `packages/search/0.2.3/.marrow.typ`:
  - `rg -n '_cached-tokens\(row.body' packages/search/0.2.3` (one hit, about line 85): `let toks = rows.map(row => _cached-tokens(row.body, _lig-get(_LIG-SEARCH-ROW + row.id)))`
  - `rg -n 'let terms = _compress-ranked\(toks' packages/search/0.2.3` (one hit, about line 86)
  - the re-attach block right after, `_join-content(rows.enumerate().map(((i, row)) => {`, which attaches `(body: row.body, tokens: toks.at(i))` per row for the next narrowed compile
  - `rg -n 'row.insert\("body", r.body\)' packages/search/0.2.3/.marrow.typ` (one hit, about line 147), which writes the body field into the asset rows
- **The inline index path** in `src/corpus.typ`, inside `#let search-index(`: `rg -n 'if body-search \{ row.insert\("body", r.body\) \}' packages/search/0.2.3/src` (one hit, about line 282).
- **`src/base.typ`** holds the `sys.inputs` readers (`_rheo-ctx`, `_rheo-spine-flat`). Every module imports it, and it imports nothing.
- **Unit tests.** `test/units.typ` imports internals from `/src/lib.typ` and asserts with `assert.eq`. The `test:` recipe in `packages/search/0.2.3/Justfile` (`rg -n '^test:' packages/search/0.2.3/Justfile`) compiles it with `typst compile --features html --root . --format pdf test/units.typ /dev/null`, prefixed with `XDG_CACHE_HOME={{cache}}`.
- The browser already treats a missing `body` as empty (see `bodyScore` in `src/score.js`), so no JS change is needed.

## Steps

1. In `src/base.typ`, add `_body-off()`. It returns `true` when `sys.inputs.at("rookery-search-body", default: "on") == "off"` and `false` for `"on"`, and panics with `@rookery/search: rookery-search-body must be "on" or "off"` for any other value. Add one short comment saying what it skips.
2. Make `_body-off` importable from `/src/lib.typ` the same way `_tokenize` is (check how `lib.typ` exposes `base.typ`'s names; if it does `#import "base.typ": *` and re-exports, nothing is needed).
3. In `.marrow.typ`, import `_body-off` alongside the existing imports from `@rookery/search:0.2.3`. When `_body-off()` is true: set `toks` to `rows.map(_ => ())` and `terms` to `rows.map(_ => "")` instead of calling `_cached-tokens`/`_compress-ranked`, skip the `_join-content` re-attach (produce `[]`), and do not insert `"body"` into the asset rows. When false, the code path must be exactly as today.
4. In `src/corpus.typ`, change `if body-search { row.insert("body", r.body) }` to `if body-search and not _body-off() { row.insert("body", r.body) }`.
5. Add `packages/search/0.2.3/test/body-off.typ`, in the same header style as `test/units.typ`, importing `_body-off` from `/src/lib.typ` and asserting `assert.eq(_body-off(), true)`. In the Justfile `test:` recipe, after the `test/units.typ` line, add:
   `XDG_CACHE_HOME={{cache}} typst compile --features html --root . --format pdf --input rookery-search-body=off test/body-off.typ /dev/null`
   Add the same line to the `check:` recipe after its `test/units.typ` line.
6. In `packages/search/0.2.3/readme.md`, add a subsection `### Skipping the body pass: rookery-search-body=off` immediately BEFORE the heading found by `rg -n '^### Ids and titles only' packages/search/0.2.3/readme.md` (one hit). Do not put it anywhere near `## The search bar`; a sibling bird inserts text there. In 5-8 sentences, cover:
   - the input and its two values;
   - that it removes the body pass build-wide, which the per-call `body-search: false` cannot do in the default asset mode;
   - the measured ~1.4s on a 1,604-row index;
   - the two uses (a development loop, and sites served by Pagefind);
   - that ids, titles and tags stay searchable.

## Non-goals

- Do NOT change the default.
- Do NOT change `body-terms`/`df-ceiling` behaviour or `#search-ideas` (the Typst-side lookup).
- Do NOT touch any JS file.

## VERIFY

Run from `packages/search/0.2.3`:
1. `just test` passes (this now includes the `rookery-search-body=off` compile).
2. `node test/parity.mjs` passes.
3. `typst compile --features html --root . --format pdf --input rookery-search-body=maybe test/body-off.typ /dev/null` exits non-zero and prints `rookery-search-body must be`.

Human follow-up after landing: time a large site's cold `rheo compile --html` with and without `--input rookery-search-body=off`, and confirm `rookery/search/index.json` has no `"body"` keys in the off build.

Touches: packages/search/0.2.3/src/base.typ, packages/search/0.2.3/src/lib.typ, packages/search/0.2.3/.marrow.typ, packages/search/0.2.3/src/corpus.typ, packages/search/0.2.3/test/body-off.typ, packages/search/0.2.3/Justfile, packages/search/0.2.3/readme.md