---
id: rookery-pagefind-body-provider-in-search-2a0b15b2
short-id: 2a0
title: Pagefind body provider in search
created-at: 2026-12-26T18:13:10+01:00
priority: 3
labels:
- feat-search-pagefind
deps:
- blocked-by:rookery-body-search-provider-interface-226b0007
closed: true
closed-at: 2026-12-26T19:59:12+01:00
---
## Goal

Give `@rookery/search`'s modal and bar full-text search by default, through [Pagefind](https://pagefind.app). When a site has a Pagefind index (built by running `pagefind --site <build>/html` after `rheo compile`), the browser loads Pagefind's own JS, and its hits are merged in after the existing name and term results. When no Pagefind index exists, nothing changes. No Typst changes.

This builds on the body-provider interface from bird `rookery-body-search-provider-interface-226b0007` (it must have landed first; it is a dependency). What that bird added, restated:
- `src/body.js` exports `setBodyProvider(p)` / `getBodyProvider()`. A provider is `{ search(text) -> Promise<Array<{ id, score }>> }`, where `text` is the query's free-text words joined by spaces and `id` is a rookery note id such as `idea:flat-ids`.
- `src/modal.js` and `src/bar.js` already call the installed provider on eligible queries (plain AND of words), gate its rows by tag clauses, de-duplicate, and append them. Installing a provider is the whole integration.

If `rg -n 'export const setBodyProvider' packages/search/0.2.3/src` finds nothing, STOP and report that the dependency has not landed. Do not re-implement it.

## Background (checked before filing)

`packages/search/0.2.3` is unreleased. Edit in place.

- **What core emits.** Bird `rookery-pagefind-markup-on-minted-pages-7bc44a96` adds `data-pagefind-body` and `data-pagefind-meta="id:<note id>"` to each minted note page's body. So every Pagefind result's `data()` resolves to an object with `meta.id` equal to the note id. Confirmed with pagefind 1.6.0: a fragment's JSON was `{"url":"/a.html","content":"…","meta":{"id":"idea:foo-bar","title":"T"},…}`. Rely only on `meta.id`; never parse `url`.
- **Pagefind's browser API (1.x).** `const pf = await import(url)`, where `url` points at `<site root>/pagefind/pagefind.js`. Then `const res = await pf.search(text)`, where `res.results` is an array, best first, and each entry has an async `data()` returning `{ url, meta, excerpt, … }`. The import rejects when the file is missing.
- **Finding the site root.** In asset mode, the index element carries the page's depth prefix: `rg -n 'rookerySearchBase' packages/search/0.2.3/src` shows `loadIndex` in `src/island.js` reading `el.dataset.rookerySearchBase` (`""` at the root, `"../"` one level down). The Pagefind URL is `new URL(base + "pagefind/pagefind.js", document.baseURI).href`. An inline-mode index has no `data-rookery-search-src`/`-base`. Inline mode exists for `file://`, where a module import cannot work anyway, so install no provider in that case.
- **Boot.** `src/search.js` exports an `init` function and auto-runs it on `DOMContentLoaded` (`rg -n 'document.addEventListener\("DOMContentLoaded", boot\)' packages/search/0.2.3/src`, one hit).
- `typst.toml`'s `[tool.rheo.source.html]` `js_scripts = [` list is dependency-first, with `search.js` last.

## Steps

1. Create `packages/search/0.2.3/src/pagefind.js` with a header comment. Export `pagefindProvider(load, limit = 50)`, where `load` is a zero-argument function returning a promise of the Pagefind module. It returns `{ search }`. `search(text)` loads the module once (memoise the promise), calls `pf.search(text)`, takes the first `limit` results, awaits their `data()` in parallel, keeps those with a string `meta.id`, and returns `[{ id, score }]`, where `score` is `limit - index` so earlier means higher.
2. In the same file, export `initPagefind(doc = document)`. It finds the first element carrying `data-rookery-search-base` (`doc.querySelector("[data-rookery-search-base]")`). If there is none, it returns `false`. Otherwise it builds the URL as above, tries `await import(url)` once, and on success calls `setBodyProvider(pagefindProvider(() => Promise.resolve(mod)))` and returns `true`. On failure it returns `false` silently. A site without Pagefind is the normal case, so log nothing.
3. In `src/search.js`, have `init` call `initPagefind()` without awaiting it before wiring, so a slow import never delays the synchronous search. Add `"pagefind"` to `js_scripts` in `typst.toml` after `"body"` and before `"search"`.
4. Add `packages/search/0.2.3/test/pagefind.test.mjs`. Test `pagefindProvider` with a fake module: `{ search: async () => ({ results: [ { data: async () => ({ meta: { id: "idea:a" } }) }, { data: async () => ({ meta: {} }) }, { data: async () => ({ meta: { id: "idea:b" } }) } ] }) }`. Assert it returns `[{ id: "idea:a", score: 50 }, { id: "idea:b", score: 48 }]` with the default limit. Index-based scores use 50 and 48 because the dropped middle result still occupies index 1. Also test that `limit` truncates, and that `load` is called once across two `search` calls.
5. In `packages/search/0.2.3/readme.md`, add a section `## Full-text search with Pagefind` immediately before `## The search bar` (`rg -n '^## The search bar' packages/search/0.2.3/readme.md`, one hit). Say:
   - Running `pagefind --site <build>/html` after `rheo compile` makes the modal and bar search every note's full text, with no configuration.
   - Without it, search falls back to the built-in 48-term index.
   - Only plain word queries use Pagefind; `|`/`-`/OR/NOT queries use the built-in index.
   - Tag clauses still apply.
   - Pagefind needs `http(s)://`, so not `file://`.
   - The core markup that makes this work is `data-pagefind-body` on minted pages.
   - A development loop can skip the Pagefind step; search then uses the built-in index (or the last Pagefind run's files, if they are still in the build directory).
   - Install Pagefind through Nix (`nixpkgs#pagefind`), and add it to a devShell or CI image.

## Non-goals

- Do NOT edit any Typst file, core, or any Justfile/flake.
- Do NOT use Pagefind's UI components (`pagefind-ui.js`, etc.). Only `pagefind.js`'s `search` API.
- Do NOT parse result URLs or excerpts; ids only.
- Do NOT add an opt-out switch.

## VERIFY

Run from `packages/search/0.2.3`:
1. `node --test test/*.test.mjs` passes, including `test/pagefind.test.mjs`.
2. `node test/parity.mjs` passes.
3. `just build` succeeds.

Human follow-up after landing (not for the worker): on a site, run `rheo compile` and then `nix shell nixpkgs#pagefind -c pagefind --site <build>/html`, serve the build directory over http, and confirm a word that appears only deep in a note's body finds that note in the modal.

Touches: packages/search/0.2.3/src/pagefind.js, packages/search/0.2.3/src/search.js, packages/search/0.2.3/typst.toml, packages/search/0.2.3/test/pagefind.test.mjs, packages/search/0.2.3/readme.md