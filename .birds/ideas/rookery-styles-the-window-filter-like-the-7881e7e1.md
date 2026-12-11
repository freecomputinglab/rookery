---
id: rookery-styles-the-window-filter-like-the-7881e7e1
short-id: '7881'
title: Styles the window filter like the filter panel
priority: 3
labels:
- feat-window-filter-look
deps:
- blocked-by:rookery-makes-an-open-window-a-link-to-its-note-0b77ecba
closed: true
---
## What

`#window(display-filter: true, display-filter-tags: (..))` emits a filter container (`[data-rookery="window-filter"]`) whose controls `@rookery/search`'s script wires up. Make those controls look exactly like `@rookery/search`'s own `#filter-panel` bar: a full-width, bordered text input, with the tag pills in a wrapping row BENEATH it (not beside it), outlined pills with a pressed wash. On a site that themes the search bar through the `--rookery-search-*` custom properties, the window filter then follows that theme automatically, as the filter panel does.

Today the controls are one flex row (input and pills side by side), and the pills wear core's tag-chip look (filled, borderless, monospace).

## The markup (emitted by core, do not change it)

```html
<div data-rookery="window-filter" data-rookery-ready="ready">   <!-- ready is set by search's script -->
  <div data-rookery="window-filter-controls">
    <input type="search" data-rookery="window-filter-input" placeholder="Filter" aria-label="Filter">
    <button type="button" class="idea-tag idea-tag-systems" data-rookery="window-filter-pill"
            data-rookery-filter-tag="systems" aria-pressed="false">systems</button>
    …
  </div>
  <figure>…</figure> …
</div>
```

The controls are hidden until `data-rookery-ready` is set, and only `@rookery/search` sets it. So any look given to the input and pills is only ever seen with search's stylesheet loaded. That is why the LOOK belongs in search's stylesheet, and core keeps only hiding and layout.

## The sites

1. Core's window-filter rules, at the end of `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src/core.css`. Find them with `rg -n 'window-filter' core/0.1.1/src/core.css` (run from `/home/lox/code/_tangled/fcl.ohrg.org/rookery`). At filing:
   - `[data-rookery="window-filter"]:not([data-rookery-ready]) > [data-rookery="window-filter-controls"] { display: none; }`, which is KEEP;
   - `[data-rookery="window-filter-controls"] { display: flex; flex-wrap: wrap; gap: 0.4em; margin-bottom: 0.75em; }`, which is CHANGE;
   - `[data-rookery="window-filter-pill"] { … }` and `[data-rookery="window-filter-pill"][aria-pressed="true"] { … }` under a comment beginning `THE PILL SHARES THE TAG CHIP'S SHAPE`, which is REMOVE;
   - `[data-rookery="window-filter"] figure[hidden] { display: none; }`, which is KEEP.
2. Search's filter-panel look, in `/home/lox/code/_tangled/fcl.ohrg.org/rookery/search/0.1.1/src/search.css`, under the heading comment `---- #panel ----` (`rg -n -- '---- #panel' search/0.1.1/src/search.css`, one hit, about line 799). The rules to mirror are `.panel { margin: 1rem 0; }`, `.panel-input { … }`, `.panel-input::placeholder { … }`, `.panel-pills { display: flex; flex-wrap: wrap; gap: 0.35rem; margin: 0.5rem 0 0; }`, `.panel-pill { … }`, `.panel-pill:hover { … }` and `.panel-pill[aria-pressed="true"] { … }`. Check whether these rules sit inside an enclosing block (for example an `@layer` or a nesting wrapper, since the file indents them). New rules must go inside the same block so they get the same cascade treatment.

## Steps

1. In core.css (site 1), replace the controls rule with the layout only: the input on its own full-width line, pills wrapping beneath it:
   ```css
   [data-rookery="window-filter-controls"] {
     display: flex;
     flex-wrap: wrap;
     column-gap: 0.35rem;
     row-gap: 0.5rem;
     margin: 1rem 0;
   }
   [data-rookery="window-filter-input"] {
     flex: 1 0 100%;
     box-sizing: border-box;
   }
   ```
   Delete the two `window-filter-pill` rules and their `THE PILL SHARES…` comment. Rewrite the neighbouring comment so it states the split: core hides the controls until ready and lays them out, and `@rookery/search`, which makes them work, gives them their look. Present tense, no "used to", no issue ids (repo CLAUDE.md).
2. In search.css (site 2), directly after the `#panel` rules and inside the same enclosing block, add a short section headed like its neighbours (`---- #window filter ----`), saying these are `@rookery/core`'s `#window(display-filter: …)` controls and that they take the filter panel's exact look. Add rules that give:
   - `[data-rookery="window-filter-input"]` every declaration `.panel-input` has, and its `::placeholder` what `.panel-input::placeholder` has;
   - `[data-rookery="window-filter-pill"]` every declaration `.panel-pill` has, `:hover` what `.panel-pill:hover` has, and `[aria-pressed="true"]` what `.panel-pill[aria-pressed="true"]` has.

   Prefer adding these selectors to the existing `.panel-input` / `.panel-pill` selector lists over copying declarations, so the two widgets cannot drift. Update the comment above each list in one line if you do. Do NOT change any declaration value.
3. Check the cascade, knowing this: `search.css` wraps its rules in `@layer search { … }` (`rg -n '^@layer search' search/0.1.1/src/search.css`, one hit), while `core.css` is UNLAYERED. Under CSS cascade layers, an unlayered declaration beats every layered one REGARDLESS OF SPECIFICITY. So raising specificity in search.css cannot win against core, and any core rule that still reaches the pill or the input will override the look from step 2. After step 1 core no longer styles the pill directly, but check for core rules that reach it indirectly, for example through its `idea-tag` / `idea-tag-<t>` classes (`rg -n '^\.idea-tag|idea-tag-' core/0.1.1/src/core.css`), a bare `button`/`input` rule, or a theme-generated `tags-color` rule. Then confirm by building the demo and reading a pill's computed style (step 5). If a core rule still wins a property, the fix is in CORE: narrow that rule with `:not([data-rookery="window-filter-pill"])` (or the input equivalent), with a one-line comment saying search styles it. Exception: a theme's per-tag colour custom properties (`--idea-tag-color`, `--idea-tag-line`, `--idea-tag-bg`) are MEANT to reach the pill, because `.panel-pill` reads them. Leave any rule that only sets those properties alone.
4. Search readme: in the `## Filtering a \`#window\`` section (`rg -n '^## Filtering a' search/0.1.1/readme.md`), add one sentence saying the controls take the same look and `--rookery-search-*` theming as `#filter-panel`.
5. Build `search/0.1.1/demo/rheo` (`just check` there builds it). Its `index.typ` already has a `display-filter` window. Measure it with headless Chromium (`chromium --headless=new --disable-gpu --no-sandbox --window-size=1200,900 --dump-dom`, injecting a probe script that writes JSON into `document.body`'s `data-out`, as `core/0.1.1/demo/rheo/geom.sh` does). Report the numbers. Do not commit the probe:
   (a) the input's width equals the controls container's content width (±1px);
   (b) every pill's top is below the input's bottom;
   (c) a pill's computed `border-radius` is `999px`, its `background-color` is transparent when unpressed, and its `border-top-style` is `solid`;
   (d) the input's `border-top-style` is `solid`, and its padding matches `.panel-input`'s.

## Non-goals

- Do NOT change the markup or `window-filter.js`.
- Do NOT change any `#filter-panel` declaration values or its behaviour.
- Do NOT change the hidden-until-ready rule or `figure[hidden]`.
- Do NOT touch `core/0.1.0/`.

## Verify

From `/home/lox/code/_tangled/fcl.ohrg.org/rookery`:

1. `cd core/0.1.1 && just test` prints `units OK`, and `cd core/0.1.1/demo/rheo && just check && just geom` passes (`demo/rheo OK`, `geom OK`).
2. `cd search/0.1.1 && just check` passes (build, node tests, parity).
3. `cd search/0.1.1/demo/rheo && just check` exits 0 with no `FAIL:` lines.
4. The four step-5 measurements hold.

Touches: core/0.1.1/src/core.css, search/0.1.1/src/search.css, search/0.1.1/readme.md