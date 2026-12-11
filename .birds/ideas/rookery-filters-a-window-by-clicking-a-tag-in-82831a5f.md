---
id: rookery-filters-a-window-by-clicking-a-tag-in-82831a5f
short-id: '82'
title: Filters a window by clicking a tag in an entry's hat
priority: 3
labels:
- feat-window-filter-chips
deps:
- blocked-by:rookery-styles-the-window-filter-like-the-7881e7e1
closed: true
---
## What

Inside a `#window(display-filter: true, display-filter-tags: (..))` container, each entry's hat shows its tag chips (`[data-rookery="tab"] > [data-rookery="tag"]`). Clicking one of those chips should do exactly what clicking the matching filter pill at the top does: toggle that pill. Pressing `systems` on an entry filters the list to systems posts. Pressing it again (on any systems chip, or on the top pill) releases it. This is implicit behaviour with no new option: any filter container whose pills name a tag makes that tag's chips clickable.

Only chips whose tag HAS a pill in the container react. A chip for a tag the filter does not offer (e.g. `post` on ohrg.org, where every entry carries it but no pill names it) stays inert and shows no pointer.

## The markup (as emitted today, confirmed in a real build)

A bottomed-out entry (link row) inside the container:

```html
<div data-rookery="window-filter" data-rookery-ready="ready">
  <div data-rookery="window-filter-controls">
    <input type="search" data-rookery="window-filter-input" …>
    <button type="button" data-rookery="window-filter-pill" data-rookery-filter-tag="systems" aria-pressed="false">systems</button> …
  </div>
  <figure><ul data-rookery="page-list">
    <li data-rookery="page-row" data-rookery-window-link="link" data-rookery-tags="post systems">
      <span data-rookery="tab">
        <span class="idea-tag idea-tag-post" data-rookery="tag" data-rookery-tags="post">post</span>
        <span class="idea-tag idea-tag-systems" data-rookery="tag" data-rookery-tags="systems">systems</span>
        <span data-rookery="date">2026-08-11</span>
      </span>
      <a href="./ideas/birdkeeping.html">Birdkeeping</a>
    </li>
  </ul></figure>
  …
</div>
```

A full (unfurled) entry carries the same `[data-rookery="tab"] > [data-rookery="tag"]` chips inside its `<summary data-rookery="window-summary">`.

Two things currently swallow a click on a chip, and both must be handled:

1. **Link row:** core makes the whole row click through to the note's page with a stretched overlay, `[data-rookery="page-row"][data-rookery-window-link] > a::after { content: ""; position: absolute; inset: 0; }` in `core/0.1.1/src/core.css`, with the row as `position: relative`. The overlay sits ABOVE the chip, so a click on a chip lands on the `<a>`. The fix is to lift the chip above the overlay with `position: relative; z-index: 1`. The chip's ancestors (`tab`, `row`'s other children) are not positioned, so this only changes stacking and does not move any other absolutely-positioned box.
2. **Full window:** the chip is a descendant of `<summary>`, so a click on it toggles the window open or closed. The script must `preventDefault()` the click when it handles a chip.

## The sites

In `/home/lox/code/_tangled/fcl.ohrg.org/rookery/search/0.1.1/`. Run each `rg` from `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

1. The wiring: `search/0.1.1/src/window-filter.js`, function `wireWindowFilter(container)` (`rg -n 'export const wireWindowFilter' search/0.1.1/src`). It already finds the pills, handles their `click` by toggling `aria-pressed`, and re-applies the filter. Read how it applies the filter after a pill toggles, and reuse that path. Do NOT write a second filter pass.
2. The stylesheet: `search/0.1.1/src/search.css`, inside its `@layer search { … }` block (`rg -n '^@layer search' search/0.1.1/src/search.css`). If a `---- #window filter ----` section exists (a sibling bird may have added it), put the rule there; otherwise add that section after the `---- #panel` section.
3. Tests: `search/0.1.1/test/windowfilter.test.mjs` (linkedom-based; `rg -n 'wireWindowFilter' search/0.1.1/test`).
4. Readme: the `## Filtering a \`#window\`` section of `search/0.1.1/readme.md` (`rg -n '^## Filtering a' search/0.1.1/readme.md`).

## Steps

1. In `wireWindowFilter`, after the pills are known, build the set of tags that have a pill (`data-rookery-filter-tag`). For every chip `[data-rookery="tab"] > [data-rookery="tag"]` inside one of the container's DIRECT-CHILD `<figure>`s, whose tag is in that set, set `data-rookery-filter-chip=""`. Read the chip's tag from its `data-rookery-tags` attribute (a single tag). Chips inside a window nested deeper in a transcluded body belong to that inner window, not to this filter, so skip them (the same direct-child rule the filter already follows for figures).
2. Add ONE delegated `click` listener on the container. If `event.target.closest('[data-rookery-filter-chip]')` is a chip inside this container, call `event.preventDefault()` and `event.stopPropagation()`, then toggle the matching pill exactly as a pill click does. The simplest correct form is to call the matching pill's `.click()`, so both paths are literally one. Keep wiring idempotent: the existing `data-rookery-ready` early return must also cover this listener, so a second `wireWindowFilter` on the same container does not add a second listener.
3. In search.css (site 2), add:
   ```css
   [data-rookery="window-filter"] [data-rookery-filter-chip] {
     position: relative;
     z-index: 1;
     cursor: pointer;
   }
   ```
   with a short comment: it lifts the chip above a link row's click-through overlay, and the attribute is set only by the script on chips that have a pill. Note that `search.css` is layered and `core.css` is not. Core must not set `position`, `z-index` or `cursor` on `[data-rookery="tag"]`; check with `rg -n 'z-index|cursor' core/0.1.1/src/core.css`. If it does, report it rather than editing core.
4. Tests in `windowfilter.test.mjs`. Extend the existing hand-built container so its link-row figures carry hat chips like the markup above (a `post` chip on every figure plus the figure's own stream chip, with pills only for the streams). Assert:
   (a) after wiring, stream chips carry `data-rookery-filter-chip` and `post` chips do not;
   (b) clicking a `systems` chip sets the `systems` pill's `aria-pressed` to `"true"` and hides the non-systems figures;
   (c) clicking a `systems` chip again releases the pill and shows all figures;
   (d) the chip click event reports `defaultPrevented === true`;
   (e) wiring the container twice, then clicking a chip once, leaves the pill pressed (no double toggle).
5. Readme: add one or two sentences to the `## Filtering a \`#window\`` section saying that clicking a tag chip in an entry's hat toggles the same filter as its pill, and that only tags with a pill react.

## Non-goals

- Do NOT change core's markup or `core.css`.
- Do NOT make chips outside a filter container clickable, or chips for tags with no pill.
- Do NOT add URL syncing or any new option.

## Verify

From `/home/lox/code/_tangled/fcl.ohrg.org/rookery`:

1. `cd search/0.1.1 && just check` passes (build, all node tests including the new assertions, parity).
2. `cd search/0.1.1/demo/rheo && just check` exits 0 with no `FAIL:` lines.
3. `rg -c 'data-rookery-filter-chip' search/0.1.1/dist/lib.js` prints at least 1.

Touches: search/0.1.1/src/window-filter.js, search/0.1.1/src/search.css, search/0.1.1/test/windowfilter.test.mjs, search/0.1.1/readme.md