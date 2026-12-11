---
id: rookery-skip-reselect-70ebbefa
short-id: '70'
title: Skip reselect
created-at: 2026-12-08T20:35:25+01:00
priority: 3
labels:
- fix-search-hover-debounce
deps: []
closed: true
closed-at: 2026-12-08T20:37:08+01:00
---
Touches: search/0.1.1/src/selection.js, search/0.1.1/test/selection.test.mjs

## Why

The search modal (`#search-modal`) selects a result row whenever the pointer enters it, and every selection runs the whole of `select` in `selection.js`: a `querySelectorAll`, an id pass over every row, the attribute writes, `scrollIntoView`, and then the `onSelect` callback, which in the modal rebuilds the preview pane and starts a `fetchNote` network request. `select` has no check for "this row is already the selected one", so re-selecting the current row repeats all of that work, including the fetch. This bird makes re-selecting the current row a no-op. A separate bird changes the modal's pointer wiring itself (in `search/0.1.1/src/modal.js`). This one only touches `selection.js` and does not need that bird first.

## Locate

All commands run from the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

- The function: `rg -n 'const select = \(i\) => \{' search/0.1.1/src` gives one hit, in `search/0.1.1/src/selection.js` (line 46 at filing), inside the `selection(list, input, onSelect)` factory. `let selected = -1;` sits just above it (line 30) and is the state it reads.
- Inside `select`, the line `const previous = selected;` comes right after the `els.length === 0` early return that calls `clear()`. Anchor: `rg -n 'const previous = selected;' search/0.1.1/src` gives one hit.
- The tests: `search/0.1.1/test/selection.test.mjs` builds rows with linkedom. Its `makeRow` stubs `row.scrollIntoView = () => {};`, and its `makeList` and `makeInput` helpers are near the top. Find them with `rg -n 'const makeRow' search/0.1.1/test`.

If an anchor is missing, widen the `rg` to the repo root. If it is still missing, stop and report the miss rather than guessing.

## Steps

1. In `select`, right after `selected` has been recomputed (the line `selected = Math.max(0, Math.min(i, els.length - 1));`), add an early return for the case where nothing would change:

   ```js
   // RE-SELECTING THE SELECTED ROW IS A NO-OP. The modal selects on pointer
   // movement, and `onSelect` there starts a preview fetch, so repeating the
   // work for a row that is already selected costs a request per event.
   // A fresh render leaves `selected` at -1 via `clear()`, so new rows never
   // take this path.
   if (
     previous === selected &&
     els[selected].getAttribute("aria-selected") === "true" &&
     input.getAttribute("aria-activedescendant") === els[selected].id &&
     els[selected].id === `${list.id}-opt-${selected}`
   ) return;
   ```

   The attribute checks are there on purpose. If the DOM was replaced under the selection without `clear()` (the existing "DOM replaced under it" test covers this kind of case), `previous === selected` alone would wrongly skip the rewrite. With the checks, the function only returns early when the row really is already in its selected state.
2. Add a test to `search/0.1.1/test/selection.test.mjs`, using the file's existing helpers (`makeList`, `makeInput`, and `selection` from `./internal.mjs`). The test should:
   - build a 3-row list with an id
   - count `onSelect` calls with a counter
   - replace each row's `scrollIntoView` with a function that also counts its calls
   - call `select(1)` twice
   - assert that `onSelect` ran once and `scrollIntoView` ran once
   - call `select(2)` and assert both counters went up by one
   - call `sel.clear()` then `select(2)` and assert `onSelect` ran again, because `clear` resets the state
3. Run the existing selection tests. They must still pass unchanged. If any of them relies on a repeated `select(i)` calling `onSelect` again, report that test by name rather than editing it.

## Non-goals

- Do not touch `modal.js`, `bar.js`, `preview.js` or any CSS. The pointer wiring is a separate bird.
- Do not add a debounce or timer here. `selection` stays synchronous.
- Do not change `move`, `clear` or the clamping behaviour.

## Verify

From `/home/lox/code/_tangled/fcl.ohrg.org/rookery/search/0.1.1`:

```sh
node --test test/*.test.mjs
just check
```

Both must pass, and the new test must appear in the `node --test` output as passing.