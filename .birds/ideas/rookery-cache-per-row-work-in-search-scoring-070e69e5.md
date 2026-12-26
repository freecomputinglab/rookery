---
id: rookery-cache-per-row-work-in-search-scoring-070e69e5
short-id: 070e
title: Cache per-row work in search scoring
created-at: 2026-12-26T18:13:02+01:00
priority: 4
labels:
- perf-search-keystroke
deps: []
closed: true
closed-at: 2026-12-26T19:58:34+01:00
---
## Goal

Typing in `@rookery/search`'s modal, bar and filter panel lags on a large rookery (one real site has 1,604 index rows). Every keystroke re-scores every row, and two of the hot helpers in `packages/search/0.2.3/src/score.js` redo per-row work whose inputs never change between keystrokes. Cache that work so a keystroke costs only the query-dependent part. Ranking output must stay byte-for-byte identical; this is a speed change only.

## Background (already true in the code)

`packages/search/0.2.3` is the unreleased dev version of the package. Edit it in place and do not create a new version directory.

- `score(hay, query)` in `src/score.js` begins with `const h = fold(hay);`. Find it with `rg -n 'const h = fold\(hay\);' packages/search/0.2.3/src` (one hit, about line 12, inside `export const score`). `hay` is a row's `name`, `text` or `id`. These are the same strings on every keystroke, yet `fold` runs on every call. `clustersCached(h)` on the next lines is already cached: see `rg -n 'const CLUSTER_CACHE' packages/search/0.2.3/src` (one hit in `src/text.js`, a module-level `Map` keyed by the folded string).
- `bodyScore(body, query)` in the same file splits the row's body on every call: `rg -n 'h.split\(" "\)' packages/search/0.2.3/src` (one hit, about line 67, inside `export const bodyScore`). The line is `const kept = h.split(" ").filter((t) => t !== "");` where `h = body.toLowerCase()`. Both `toLowerCase` and the split depend only on `body`.
- Callers run per keystroke with no debounce: `src/modal.js` `render` (calls `searchSplit`), `src/bar.js` `render` (calls `searchSplit`), and `src/panel.js` `apply` (calls `score` directly). All of them benefit from caching inside `score.js`, so none of them needs editing.
- `score.js` has a Typst twin (`src/score.typ`), and `just parity` (`node test/parity.mjs`) checks that the two agree number for number. Caching changes no outputs, so parity must still pass unchanged. Do NOT touch `score.typ`.

## Steps

1. In `packages/search/0.2.3/src/score.js`, add a module-level `const FOLD_CACHE = new Map();` and a helper `const foldCached = (s) => { let v = FOLD_CACHE.get(s); if (v === undefined) { v = fold(s); FOLD_CACHE.set(s, v); } return v; };`. In `score`, change `const h = fold(hay);` to `const h = foldCached(hay);`. Leave `const q = fold(query);` alone, because the query changes on every keystroke and caching it would only grow the map.
2. In the same file, add `const TERMS_CACHE = new Map();` and a helper `termsCached(body)` that returns `{ h, kept }`, where `h = body.toLowerCase()` and `kept = h.split(" ").filter((t) => t !== "")`, memoised by `body`. In `bodyScore`, take `h` and `kept` from `termsCached(body)` instead of computing them inline. Make sure every later use of `h` and `kept` in `bodyScore` still sees the same values. `kept` must not be mutated anywhere. Check that `bodyScore` only reads it, with `.includes` and indexing.
3. Add one header comment line above the two caches. Say that they key on row strings, which are fixed for a page's lifetime, so they are bounded by the corpus. Follow the repo's comment style: present tense, no history.
4. Add `packages/search/0.2.3/test/scorecache.test.mjs`, modelled on `test/search.test.mjs`'s imports. Assert that calling `score("Flat ids", "flt")` twice returns the same number both times, and the same as before caching. Hard-code the value after computing it once with the unmodified function in the same test, by calling it on a fresh string that cannot be cached yet. Do the same for `bodyScore("alpha beta gamma", "bet")`.

## Non-goals

- Do NOT add debounce or `requestAnimationFrame` to `modal.js`, `bar.js` or `panel.js`.
- Do NOT change any ranking rule, score, or the Typst side.
- Do NOT cache the query side of anything.
- Do NOT touch `src/text.js`.

## VERIFY

Run from `packages/search/0.2.3`:
1. `node --test test/*.test.mjs` passes, including `test/scorecache.test.mjs`.
2. `node test/parity.mjs` passes.
3. `rg -n 'foldCached\(hay\)' src/score.js` prints one hit.

Touches: packages/search/0.2.3/src/score.js, packages/search/0.2.3/test/scorecache.test.mjs