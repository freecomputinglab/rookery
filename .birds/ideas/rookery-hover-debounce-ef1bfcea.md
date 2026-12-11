---
id: rookery-hover-debounce-ef1bfcea
short-id: ef
title: Hover debounce
created-at: 2026-12-08T20:35:25+01:00
priority: 3
labels:
- fix-search-hover-debounce
deps: []
closed: true
closed-at: 2026-12-08T20:37:15+01:00
---
Touches: search/0.1.1/src/modal.js

## Why

In the search modal (`#search-modal`), moving the mouse across the result list selects each row the pointer crosses. Every selection rebuilds the preview pane and starts a `fetchNote` request for that note's page, so sweeping the pointer across N rows starts N fetches, and the pane flickers through each one. There is a second problem. Each row's listener is `pointerenter`, which also fires when the row moves under a pointer that is standing still. That happens when `scrollIntoView` scrolls the list during arrow-key navigation, and when `render` rebuilds the rows on every keystroke. So a mouse that is resting over the list steals the selection from the keyboard.

This bird makes two changes:
- (a) Only actual pointer movement selects a row.
- (b) The preview is debounced, so the pane is only rebuilt once the selection settles.

This bird does not depend on any other. Another bird makes `select` a no-op when it re-selects the row that is already selected (in `search/0.1.1/src/selection.js`). The two combine well, but this bird must not edit `selection.js`.

## Locate

Run all commands from `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

- Row listener: `rg -n 'row.addEventListener\("pointerenter"' search/0.1.1/src` gives one hit in `search/0.1.1/src/modal.js` (line 152 when this was filed). It is inside the `for (const [i, hit] of hits.entries())` loop in `render`, which is inside `wireModal = (dialog, signal) =>`.
- Preview wiring: `rg -n 'selection\(list, input, \(\) => renderPreview\(\)\)' search/0.1.1/src` gives one hit in `modal.js` (line 122): `const sel = selection(list, input, () => renderPreview());`.
- `renderPreview` itself: `rg -n 'const renderPreview = \(\) => \{' search/0.1.1/src` (line 46). It bumps `previewGen` and clears the pane. Its `.then` paint is already guarded by `previewGen`, so stale fetches cannot paint. Leave that guard alone.
- The no-hits path in `render` bumps `previewGen += 1` directly. Anchor: `rg -n 'previewGen \+= 1' search/0.1.1/src`.
- `signal` is the `AbortSignal` passed to `wireModal`. Every listener in the file is registered with `{ signal }`.

If an anchor is missing, widen the search to the repo root. If it is still missing, stop and report the miss.

## Steps

1. **Select only on actual pointer movement.** Replace the `pointerenter` row listener with a `pointermove` listener that ignores events where the pointer has not moved. Declare one `let lastPointer = null;` in `wireModal`'s scope, next to `previewGen`. It must not go inside `render`, because it has to survive re-renders. Then use:

   ```js
   row.addEventListener("pointermove", (ev) => {
     // A pointer at rest must not select. The list scrolls under a still
     // pointer (keyboard `scrollIntoView`) and is rebuilt under it on every
     // keystroke; some engines report that with a synthetic move at the same
     // coordinates, which this comparison discards.
     if (lastPointer !== null && lastPointer.x === ev.clientX && lastPointer.y === ev.clientY) return;
     lastPointer = { x: ev.clientX, y: ev.clientY };
     if (sel.index() !== i) select(i);
   }, { signal });
   ```

   `sel.index()` already exists: `selection` returns `index: () => selected`.
2. **Debounce the preview.** Change the `onSelect` callback passed to `selection(..)` so it schedules `renderPreview` instead of calling it directly. Use leading and trailing edges: the first selection after a quiet period renders immediately, so opening the modal and the first arrow key show a preview straight away, and a run of selections renders once more after the run stops. Write it inline in `modal.js`. Do not use `urlstate.js`'s `debounce`, because it is trailing-only and has no cancel.

   ```js
   // ONE PREVIEW PER SETTLED SELECTION. A pointer sweep or a held arrow key
   // selects a row every few milliseconds, and each preview is a fetch; 120ms
   // is below the pause a reader makes on a row they mean to look at.
   const PREVIEW_DELAY = 120;
   let previewTimer = null;
   let previewDirty = false;
   const schedulePreview = () => {
     if (previewTimer === null) {
       renderPreview();
     } else {
       previewDirty = true;
       clearTimeout(previewTimer);
     }
     previewTimer = setTimeout(() => {
       previewTimer = null;
       if (previewDirty) { previewDirty = false; renderPreview(); }
     }, PREVIEW_DELAY);
   };
   signal.addEventListener("abort", () => clearTimeout(previewTimer));
   ```

   Put this above the `selection(..)` call, then pass `() => schedulePreview()` in place of `() => renderPreview()`. Keep the existing long comment above that call. Edit only its wording if it says the preview renders on every select.
3. **Keep the no-hits path consistent.** In `render`'s `hits.length === 0` branch, a trailing `renderPreview` that is still pending would run later, and `renderPreview` with no hit only empties the pane. That would wipe the "No match found" message. So in that branch, next to `previewGen += 1`, add `clearTimeout(previewTimer); previewTimer = null; previewDirty = false;`.
4. Do not change anything else in `render`, `renderPreview` or the keydown handler. Keyboard navigation still goes through `sel.move`, so it gets the debounce through `onSelect` automatically.

## Non-goals

- Do not edit `selection.js`, `bar.js` (the dropdown has no pointer-selects JS, so its hover is CSS-only), `preview.js` or `search.css`.
- Do not add a fetch abort or `AbortController` to `fetchNote`. The `previewGen` guard already discards stale paints.
- Do not change the hover CSS rule `.rookery-search-row[data-rookery-search-selected="true"]:not(:hover)`.
- Do not add a linkedom test for pointer events. linkedom has no layout or pointer events, and `test/browser/modal.mjs` needs a built demo and a browser.

## Verify

From `/home/lox/code/_tangled/fcl.ohrg.org/rookery/search/0.1.1`:

```sh
just build
node --test test/*.test.mjs
just check
rg -n '"pointerenter"' src/modal.js   # expect no output
rg -n 'schedulePreview' src/modal.js  # expect the definition and the selection(..) call
```

Post-landing, for the human: `cd search/0.1.1/demo/rheo && just check`, then run `test/browser/modal.mjs`. Then, by hand, open the modal, rest the mouse over the list and hold ArrowDown. The selection should follow the keyboard, and sweeping the mouse should load only the preview of the row it stops on.