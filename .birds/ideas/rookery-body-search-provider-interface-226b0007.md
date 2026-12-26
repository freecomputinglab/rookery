---
id: rookery-body-search-provider-interface-226b0007
short-id: '226'
title: Body search provider interface
created-at: 2026-12-26T18:13:02+01:00
priority: 3
labels:
- feat-search-pagefind
deps: []
closed: true
closed-at: 2026-12-26T19:58:10+01:00
---
## Goal

Give `@rookery/search`'s browser search a pluggable **body provider**: an optional asynchronous source of full-text hits that the modal and the bar merge in after their synchronous results. This bird adds the interface, the merge, and the wiring, with NO real provider. When no provider is supplied, behaviour is identical to today. A later bird adds a Pagefind provider on top of this one.

## Design (decided, do not redesign)

A provider is an object with one method:

```js
// provider.search(text) -> Promise<Array<{ id: string, score: number }>>
```

`text` is the query's free text: the values of its text atoms joined by single spaces. A provider returns the ids of notes whose full text matches every word, best first. It never sees tag clauses.

Merging rules:
- The synchronous `searchSplit` result is rendered immediately, exactly as today.
- When a provider exists and the query is **provider-eligible**, the provider is called. When it resolves, every returned id that is not already in the synchronous hits AND whose row passes the query's tag clauses is appended after the synchronous hits, as `{ ...row, score, kind: "body" }`, in the provider's order.
- **Provider-eligible** means: the query has at least one text atom (`t === "atom"` and `f === ""`), and its RPN contains no `|` op and no `!` op (`{ t: "op", v: "|" }` / `v: "!"`). Anything else gets synchronous results only. A provider matches an AND of words, and evaluating OR or NOT over it would be wrong.
- **Tag gating of provider rows** reuses `evalClauses` from `src/tagquery.js`. Its resolver answers a text atom with `{ matched: true, score: 0, tier: "body" }` and a `tags` atom exactly as `_resolve` in `src/score.js` does. Copy that branch: find it with `rg -n 'const _resolve = ' packages/search/0.2.3/src`, one hit, about line 153. A row is kept when the result's `matched` is true.
- A result that arrives after a newer keystroke is dropped. Use a generation counter, the same pattern `renderPreview` in `src/modal.js` already uses for its fetch race: `rg -n 'previewGen' packages/search/0.2.3/src` shows it.
- The merged list respects the caller's existing `limit`: append only until the total reaches `limit` (no cap when `limit` is `null`/`undefined`).

## Background (already true in the code)

`packages/search/0.2.3` is unreleased. Edit it in place.

- `src/modal.js`: `rg -n 'const render = \(\) => \{' packages/search/0.2.3/src/modal.js` (one hit, about line 147, inside `wire`). It calls `searchSplit(corpus, split, limit)` (about line 164) and renders each hit with `renderRow(hit, terms, atoms)` (about line 172). It is bound with `input.addEventListener("input", render)` (about line 219).
- `src/bar.js`: `rg -n 'const render = \(\) => \{' packages/search/0.2.3/src/bar.js` (one hit, about line 38). It loops `for (const hit of searchSplit(rows, split, limit))` (about line 63) and appends `renderRow(...)`.
- RPN tokens come from `splitQuery` in `src/tagquery.js` (`rg -n 'export const splitQuery' packages/search/0.2.3/src`). Atoms are `{ t: "atom", f, v }`, where `f` is `""` for text and `"tags"` for a tag clause. Ops are `{ t: "op", v }` with `v` one of `"&"`, `"|"`, `"!"`.
- `packages/search/0.2.3/typst.toml` lists source-mode modules under `[tool.rheo.source.html]` in `js_scripts = [`, dependency-first, with `search.js` last. A new module must be added before every module that imports it.
- `src/panel.js` (the filter panel) is out of scope. It has its own `bodyIndex` option and its own loop.

## Steps

1. Create `packages/search/0.2.3/src/body.js` with a header comment and three exports, each a pure function:
   - `providerText(rpn)`: returns the joined text-atom values when the query is provider-eligible (per the rules above), else `null`.
   - `gateRow(rpn, row)`: true when `row` passes the tag clauses, as specified above. Fold tags the same way `searchSplit` does (`(row.tags ?? []).map(fold)`, with `fold` imported from `./text.js`).
   - `mergeBody(hits, providerHits, rowsById, rpn, limit)`: returns a new array of the hits followed by the gated, de-duplicated provider rows, capped at `limit`. `rowsById` is a `Map` from id to row. Unknown ids are skipped.
2. In `src/modal.js`'s `wire`, accept an optional provider. Read it from a module-level setter: export `setBodyProvider(p)` from `body.js`, storing it in a module variable, plus `getBodyProvider()`. Do it this way so a later bird can install a provider without changing every call site. In `render`, after the synchronous rows are drawn: if `getBodyProvider()` is non-null and `providerText(split.rpn)` is non-null, bump a generation counter, await `provider.search(text)`, drop the result if the counter has moved on, otherwise compute `mergeBody(...)` and render only the appended rows with the same `renderRow` call. Build `rowsById` once per index load, not per keystroke. A provider that rejects is ignored, so the synchronous results stand.
3. Do the same in `src/bar.js`'s `render`.
4. Add `"body"` to `js_scripts` in `typst.toml`, before `"modal"` and `"bar"` and after `"tagquery"` and `"text"`.
5. Re-export `setBodyProvider` from `src/search.js` beside the existing `export { score, bodyScore, search } from "./score.js";` line, following that file's own comment about importing as well as re-exporting.
6. Add `packages/search/0.2.3/test/body.test.mjs`. Cover `providerText`: plain words give a joined string; a query with `|` gives `null`; a query with `-word` gives `null`; a `tags:`-only query gives `null`. Cover `gateRow` with and without a `tags:` clause. Cover `mergeBody`: de-duplication, the `limit` cap, unknown ids skipped, and tag-gated rows dropped.

## Non-goals

- Do NOT implement any real provider (no Pagefind, no fetch).
- Do NOT change `searchSplit`, `score`, `bodyScore` or anything with a Typst twin. `just parity` must be unaffected.
- Do NOT touch `src/panel.js`.
- Do NOT add debounce.

## VERIFY

Run from `packages/search/0.2.3`:
1. `node --test test/*.test.mjs` passes, including `test/body.test.mjs`.
2. `node test/parity.mjs` passes.
3. `just build` succeeds (vite bundles the new module).

Touches: packages/search/0.2.3/src/body.js, packages/search/0.2.3/src/modal.js, packages/search/0.2.3/src/bar.js, packages/search/0.2.3/src/search.js, packages/search/0.2.3/typst.toml, packages/search/0.2.3/test/body.test.mjs