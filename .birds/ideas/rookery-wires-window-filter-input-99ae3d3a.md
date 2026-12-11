---
id: rookery-wires-window-filter-input-99ae3d3a
short-id: '99'
title: Wires window filter input
priority: 3
labels:
- window-filter-input
deps:
- blocked-by:rookery-adds-filter-input-to-window-583048af
closed: true
---
## What

`@rookery/core`'s `#window(display-filter: true, display-filter-tags: (..))` emits a
filter container whose controls are hidden and inert: core ships no JavaScript.
Wire them up in `@rookery/search`'s script, which already runs on every page that
imports that package.

Behaviour, per container:

- mark it ready (`data-rookery-ready="ready"`) so core.css reveals the controls;
- typing in the text box keeps only the windows whose visible title contains the
  typed text (case-insensitive, trimmed; empty text keeps everything);
- clicking a pill toggles its `aria-pressed` between `"true"` and `"false"`;
  with any pill pressed, a window survives only if it carries AT LEAST ONE pressed
  tag ("any" — a second pill widens);
- text and pills compose with AND;
- a window that fails is hidden by setting the `hidden` attribute on its
  `<figure>`; a window that passes has `hidden` removed.

Touches: search/0.1.1/src/window-filter.js, search/0.1.1/src/search.js, search/0.1.1/test/windowfilter.test.mjs, search/0.1.1/test/internal.mjs, search/0.1.1/demo/rheo/content/index.typ, search/0.1.1/readme.md

Paths are relative to the rookery repository root. Depends on "Adds
display-filter and display-filter-tags to #window" (core), which defines the markup.

## The markup you read (emitted by core, do not change it)

```html
<div data-rookery="window-filter">
  <div data-rookery="window-filter-controls">
    <input type="search" data-rookery="window-filter-input" ...>
    <button type="button" data-rookery="window-filter-pill"
            data-rookery-filter-tag="systems" aria-pressed="false">systems</button>
  </div>
  <figure> ...one window... </figure>
  <figure> ... </figure>
</div>
```

Each window is a DIRECT CHILD `<figure>` of the container. Inside it, the element
carrying the note's tags is either a full window root
(`[data-rookery="window"]`) or a link row (`li[data-rookery-window-link]`); both
carry `data-rookery-tags="a b c"` (space-joined, attribute absent when untagged).
The title to match is:
- link row: the text of its `<a>` (the row's direct `a` child);
- full window: the text of `[data-rookery="window-title"]` inside its summary,
  falling back to the figure's own textContent if absent.
Consider only direct-child figures — a window nested inside a transcluded body is
never filtered on its own. A figure with no tag-carrying element counts as untagged.

## Background you need

- Entry point: `search/0.1.1/src/search.js`, function `init`
  (`rg -n 'export const init = async' search/0.1.1/src`). Panels are wired there,
  each feature in its own try/catch:
  `rg -n 'try \{ initPanels\(\); \}' search/0.1.1/src` (one hit, ~line 104).
  Add `try { initWindowFilters(); } catch (err) { console.error("@rookery/search: window filters could not be initialised.", err); }`
  right after the panels block, and import it at the top next to
  `import { initPanels, wirePanel } from "./panel.js";`. Also add it to the same
  export list and global object the panels are exported in (look for the other
  `initPanels` references in search.js, ~lines 54 and 231) so re-wiring after a
  `rheo watch` morph reaches it the same way.
- Reuse the pill predicate: `export const passesTags = (row, pressed, mode)` in
  `search/0.1.1/src/panel.js` (`rg -n 'export const passesTags' search/0.1.1/src`).
  It takes `{ tags: Set }`, a `Set` of pressed tags, and `"any"`/`"all"`. Import
  it; do not write a second copy.
- Wiring must be idempotent (init can run again after a live-reload morph): skip a
  container that already has `data-rookery-ready`.
- Tests: node `--test` with `linkedom`; see `search/0.1.1/test/island.test.mjs`
  for the `parseHTML` pattern and `search/0.1.1/test/internal.mjs` for how
  internals are re-exported to tests (`export { passesTags } from "../src/panel.js";`).
- The JS bundle is `dist/lib.js`, rebuilt by `just build`; the Typst side needs no
  change — importing `@rookery/search` already delivers the script.

## Steps

1. Create `search/0.1.1/src/window-filter.js` exporting
   `wireWindowFilter(container)` (wires one container) and `initWindowFilters(root = document)`
   (finds every `[data-rookery="window-filter"]` under `root` and wires each in its
   own try/catch). Use the `input` event on the text box and `click` on pills.
   Header comment in the repo's style: what it wires and why core cannot.
2. Hook it into `search.js` as described above.
3. Re-export `wireWindowFilter` and `initWindowFilters` from
   `search/0.1.1/test/internal.mjs`.
4. Write `search/0.1.1/test/windowfilter.test.mjs` building a container by hand
   with three figures: a link row tagged `systems`, a link row tagged `reviews`,
   and a full-window figure tagged `general` whose title is "Birdkeeping". Assert:
   (a) after wiring, the container has `data-rookery-ready`;
   (b) pressing the `systems` pill hides the other two figures;
   (c) pressing `reviews` as well shows both link rows ("any");
   (d) unpressing both and setting the input to "bird" (dispatch an `input` event)
   leaves only the Birdkeeping figure visible;
   (e) wiring twice does not double-toggle a pill on one click.
5. Search demo: in `search/0.1.1/demo/rheo/content/index.typ` add one
   `#window(tagged: .., unfurl: 0, display-filter: true, display-filter-tags: (..))`
   over tags the demo's notes actually carry (the file already imports `window`
   from `@rookery/core:0.1.1`).
6. readme: add a short section `## Filtering a \`#window\`` after the
   `#filter-panel` section (`rg -n '^## \`#filter-panel\`' search/0.1.1/readme.md`),
   showing the call and stating: core emits the controls, this package's script
   makes them work, pressed pills widen, text and pills AND together, no URL sync.

## Do NOT

- Do not change core, `panel.js` behaviour, or `#filter-panel`.
- Do not add URL syncing or an any/all option.
- Do not hide rows with a class or inline style — use the `hidden` attribute on the
  figure.

## VERIFY

From the rookery repo root:

1. `cd search/0.1.1 && just check` — build, unit suite (including the new
   `windowfilter.test.mjs`) and parity all pass.
2. `cd search/0.1.1/demo/rheo && just check` — exits 0 with no `FAIL:` lines.
3. `rg -c 'data-rookery="window-filter"' search/0.1.1/demo/rheo/build/html/index.html`
   prints 1.
4. `rg -c 'initWindowFilters' search/0.1.1/dist/lib.js` prints at least 1.