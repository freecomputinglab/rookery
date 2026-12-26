---
id: rookery-modal-waits-for-body-hits-before-saying-962c4dc6
short-id: '962'
title: Modal waits for body hits before saying no match
created-at: 2026-12-26T20:00:14+01:00
priority: 1
labels:
- austringer
- feat-search-pagefind
deps: []
closed: true
closed-at: 2026-12-26T20:01:51+01:00
---
## Goal

With a body provider installed (Pagefind), a query that only full-text search can answer briefly shows "No match found" in `@rookery/search`'s modal preview pane before the provider's rows arrive and replace it. While a provider call is pending and the synchronous list is empty, show a neutral pending message instead. Say "No match found" only once the provider has answered empty, failed, or was never called.

## Background (checked)

`packages/search/0.2.3` is unreleased. Edit it in place.

- In `src/modal.js` `render`, the empty-list branch writes the filler text: `rg -n '"No match found"' packages/search/0.2.3/src/modal.js` (one hit, in a `status === "pending" ? ... : status === "loaded" ? "No match found" : ...` chain). The same block sets `preview.dataset.rookerySearchLoading` for the index-pending case. Reuse that flag for the provider-pending case, so the existing spinner style applies.
- Further down the same `render`, the provider call: `rg -n 'const gen = \+\+bodyGen' packages/search/0.2.3/src/modal.js`. Its `.then` drops stale answers with `if (gen !== bodyGen) return;`, appends merged rows, and selects row 0 when the list was empty. Provider eligibility comes from `providerText` in `src/body.js`.
- A rejected provider is already ignored. It must still end in "No match found" when nothing synchronous matched.

Touches: packages/search/0.2.3/src/modal.js, packages/search/0.2.3/test/body.test.mjs

## Steps

1. In `render`, work out before the empty branch whether a provider call will happen (a provider is installed and `providerText(...)` is eligible, the same test the call site uses). If it will and there are no synchronous hits, write `"Searching note text…"` and set `rookerySearchLoading`, instead of "No match found".
2. In the provider `.then`, when the answer is current (`gen === bodyGen`) but adds no rows, write "No match found" and clear the loading flag. Do the same in the rejection handler. When it adds rows, the existing `select(0)` replaces the filler, so make sure the loading flag is cleared there too.
3. In `test/body.test.mjs`, add a case using the file's existing DOM setup. Install a provider whose promise you resolve by hand, type a query with no synchronous hits, and assert that the preview says "Searching note text…". Resolve with `[]` and assert "No match found".

## Done when

`node --test test/*.test.mjs` passes (run `pnpm install` from the repo-root shell first if `node_modules` is missing), and `just parity` passes. Neither change touches `score.js`, so parity should be unaffected.