---
id: rookery-abort-search-s-first-rehydrate-pass-0663b3ed
short-id: '06'
title: Abort search's first rehydrate pass
created-at: 2026-12-18T10:32:54+01:00
priority: 4
labels:
- fix-search-rehydrate-wiring
deps: []
closed: true
closed-at: 2026-12-18T10:43:38+01:00
---
## Problem

Under rheo's dev server (`rheo watch --open`, which is what bower's `just dev` runs), a content edit is morphed into the live page and every package's rehydrate hook re-runs its `init()`. After one such morph, `#search-modal` shows the selected note's preview in BOTH panes: the left pane (the result list) fills with the same rendered note as the right pane (the preview). Reported from bower's docs site; reproduced against a bower dev server, and the cause is entirely inside `@rookery/search`.

## Cause (already diagnosed — do not re-investigate)

1. `search/0.2.0/src/search.js` gets each `init()` pass's AbortSignal from a helper named `wiring`, which asks `globalThis.RheoRehydrate.wiring(key)` (from the `@rheo/rehydrate` package) and otherwise falls back to `new AbortController().signal`. `RheoRehydrate.wiring(key)` aborts the controller it previously issued for `key`. The fallback aborts nothing.
2. On first page load `RheoRehydrate` does not exist yet when `search.js` runs. `search.js` is a `type="module"` script, and module scripts run as soon as parsing finishes (`document.readyState` is already `"interactive"`, so `boot()` runs at once). `rheo/rehydrate/lib.js` is a classic `defer` script that comes LATER in the document, so it runs after. The first pass therefore takes the fallback signal, and nothing can ever abort it.
3. After a morph, the second pass's `RheoRehydrate.wiring(document)` has no earlier controller to abort, so the first pass's listeners stay live. Measured in Chromium against bower's dev page: the modal's `.rookery-search-input` has 1 `input` listener before the morph and 2 after.
4. The morph also moves nodes around. Idiomorph reuses the OLD `.rookery-search-preview` `<div>` as the NEW `.rookery-search-list` and throws the old list node away. The first pass's closure in `src/modal.js` (`wireModal`) still holds that `<div>` as its `preview`, so its `renderPreview` writes the note into what is now the left pane. The second pass renders correctly into the real preview pane. Result: the same note in both panes.

The source comment above `wiring` says the fallback "is only reached on a rheo too old to have injected the helper". Point 2 shows that is false. It is reached on every first load.

`search/0.2.0/src/panel.js` has an identical `wiring` helper with the same flaw. Its `#panel` widgets keep a stale first-pass `input` listener after a morph in exactly the same way.

## Fix

Stop depending on `RheoRehydrate` for this. Give each file its own per-key registry that ALWAYS aborts the previous controller for that key, so the first pass can be dropped no matter which script loaded first. This also keeps `search.js`'s `document` key from colliding with other packages that call `RheoRehydrate.wiring(document)` through the shared global (slipshow does).

## Steps

1. In `search/0.2.0/src/search.js`, find the helper:
   `rg -n 'RheoRehydrate\?\.wiring\?\.\(key\)' search/0.2.0/src` (two hits: `search.js` around line 95, `panel.js` around line 87). The `search.js` one is the `const wiring = (key) =>` just above `export const init = async () => {`.
   Replace that `const wiring = ...` definition with exactly:

   ```js
   const passes = new WeakMap();
   const wiring = (key) => {
     passes.get(key)?.abort();
     const controller = new AbortController();
     passes.set(key, controller);
     return controller.signal;
   };
   ```

2. In the same file, rewrite the comment block directly above it, the one that starts `// \`@rheo/rehydrate\` keeps the controller bookkeeping.` and ends `...there is no previous pass to drop.` Keep the paragraphs above it that explain why passes need dropping. Replace that block with 3–5 present-tense lines that say:
   - the registry is this module's own, keyed by the object a pass wires (a `WeakMap`, so it holds no detached node alive);
   - it does not use `RheoRehydrate.wiring`, because on first load this module runs before `@rheo/rehydrate`'s deferred script, so the first pass would get a signal nothing can abort;
   - a module-local map also keeps this package's `document` key apart from other packages that wire `document`.
   Follow the repo's comment rules in `CLAUDE.md`: describe the present, no history, no bird ids.
3. Do the same in `search/0.2.0/src/panel.js`: replace its `const wiring = (key) =>` (found by the same `rg`) with the same five-line registry. Rewrite the comment block above it, from `// \`@rheo/rehydrate\` keeps the per-key controller bookkeeping` through `...there is no previous pass to drop.`, to the same 3–5 lines. The earlier paragraphs of that comment (about surviving inputs) stay.
4. Add a real-browser regression suite at `search/0.2.0/test/browser/rehydrate.mjs`. Model it on `search/0.2.0/test/browser/modal.mjs` (same imports from `../../../../test/browser/harness.mjs`, same `ROOT`, same `requireBuild` call, same `run(...)` shape and `DIALOG` selector). Per engine:
   1. Open `index.html` from `serve(ROOT)` and wait for the page to load.
   2. In `page.evaluate`, imitate what the morph does to the panes. Take `const panes = document.querySelector(".rookery-search-panes")`, `list = panes.querySelector(".rookery-search-list")`, `prev = panes.querySelector(".rookery-search-preview")`. Turn `prev` into the list: `prev.className = "rookery-search-list"`, `prev.setAttribute("role", "listbox")`, `prev.replaceChildren()`. Create a fresh `div` with class `rookery-search-preview`. Then `panes.replaceChildren(prev, freshPreview)`.
   3. Run the rehydrate hooks the way rheo does: `for (const r of globalThis.__rheoRehydrate ?? []) r();`. Then wait about 500ms for `init()` to settle.
   4. Open the modal by clicking `.rookery-search-trigger`, type a word taken from a row title (reuse modal.mjs's `wordFrom` approach) into `${DIALOG} .rookery-search-input`, and wait until `${DIALOG} .rookery-search-preview [data-rookery="window"]` exists.
   5. Assert `await page.locator(`${DIALOG} .rookery-search-list [data-rookery="window"]`).count() === 0`, with a message saying a stale first-pass wiring rendered the preview into the list pane.
   6. Assert `page.errors` is empty.
   If step 5 never finds a preview window because the demo's notes do not fetch, assert instead that the list pane contains no `.rookery-search-preview-empty`, `.rookery-search-keyword` or `[data-rookery="window"]`. Either form catches the bug. Say which one you used in your report.
5. Confirm the new suite FAILS before your steps 1–3 and PASSES after. If you have already made the edits, check the failing half by temporarily restoring the old one-line `wiring` in `search.js` only, then put the fix back.

## Non-goals

- Do not touch `slipshow`, `todos` or `pinboard`. They have the same helper and a separate bird covers them.
- Do not change `src/modal.js`, the CSS, or the order of scripts in `typst.toml`. Do not add ids to the panes to steer Idiomorph. Once the stale pass is aborted, the moved nodes are harmless.
- Do not edit `@rheo/rehydrate` or anything outside `search/0.2.0/`.
- Do not bump the package version.

## VERIFY

Run from the repo root (`/home/lox/code/_tangled/fcl.ohrg.org/rookery`), inside its devShell (direnv provides Playwright):

```bash
rg -n 'RheoRehydrate' search/0.2.0/src            # expect: no hits in search.js or panel.js code (comments may name it)
cd search/0.2.0 && just check                      # unit tests + parity pass
cd demo/rheo && just check && cd ../../../..       # demo builds
node search/0.2.0/test/browser/rehydrate.mjs       # prints "ok ..." for webkit, chromium, firefox
node search/0.2.0/test/browser/modal.mjs           # existing modal suite still passes
```

## Human follow-up (not part of VERIFY)

Bower resolves `@rookery` from this checkout through `rookery-path` in its `bower.toml`. After landing, run `just dev` in `~/code/_fcl/bower`, edit any twig, open the search (Ctrl-K), type `twig`, and check that the left pane shows only result rows.

Touches: search/0.2.0/src/search.js, search/0.2.0/src/panel.js, search/0.2.0/test/browser/rehydrate.mjs