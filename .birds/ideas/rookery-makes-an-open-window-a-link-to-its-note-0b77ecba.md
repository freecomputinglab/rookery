---
id: rookery-makes-an-open-window-a-link-to-its-note-0b77ecba
short-id: 0b
title: Makes backlink page rows react like link rows
priority: 3
labels:
- feat-open-window-link
deps:
- blocked-by:rookery-sizes-page-rows-like-the-text-around-9c643613
closed: true
---
## What

A `#window` that bottoms out at its unfurl limit renders as a link row (`li[data-rookery="page-row"][data-rookery-window-link]`). That row already answers the pointer: hovering anywhere tints the whole row with `var(--idea-link-color, …)`, the cursor is a pointer, and clicking anywhere follows the row's link. Give the PAGE rows in a minted note's **Backlinks** list the same behaviour. They are the same row shape but carry no marker, so today only their link text reacts.

Open windows are NOT part of this. Clicking an open window's header folds it, exactly as today. Nothing in this bird changes any `[data-rookery="window"]` rule.

## The markup (emitted by `core/0.1.1/.marrow.typ`, confirmed in `core/0.1.1/demo/rheo/build/html/ideas/tag-hat.html`)

```html
<footer class="idea-footer" data-rookery="footer">
  <div class="idea-context" data-rookery="context"> <h2 …>Context</h2>
    <ul data-rookery="page-list"><li class="idea-page-row" data-rookery="page-row"><a href="../tags.html#idea:tag-hat">Tags</a></li></ul>
  </div>
  <div class="idea-backlinks" data-rookery="backlinks"> <h2 …>Backlinks</h2>
    <ul data-rookery="page-list"><li class="idea-page-row" data-rookery="page-row"><a href="../index.html">Index</a></li></ul>
  </div>
</footer>
```

The Backlinks list may also contain NOTE backlinks, rendered as `<figure>`-wrapped `#window`s. Those are windows, not page rows, and are out of scope. A page whose href cannot be resolved renders as plain text with no `<a>`. Such a row has nothing to follow and must not get a pointer.

## The sites

In `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src/core.css`. Run each `rg` from `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1`. Each printed one hit at filing, and line numbers are hints only.

1. The link-row rules to generalise sit under the comment beginning `A page-row that's a bottomed-out WINDOW` (about line 691):
   `rg -n "A page-row that's a bottomed-out WINDOW" src/core.css`
   Three rules follow it: `[data-rookery="page-row"][data-rookery-window-link] { position: relative; cursor: pointer; }`, the `> a::after` stretch, and the `:not([data-rookery-no-bg]):hover` tint.
2. The anchor hover fill, a rule whose selector list includes `[data-rookery="window"] a:not([href^="http"]):hover,` and `[data-rookery="footer"] a:not([href^="http"]):hover {`, setting `background-color: var(--idea-link-color, …)` (about line 532):
   `rg -n '^\[data-rookery="footer"\] a:not\(\[href\^="http"\]\):hover \{' src/core.css`

## Steps

1. Let `R` be the selector list `[data-rookery="page-row"][data-rookery-window-link], [data-rookery="backlinks"] [data-rookery="page-row"]:has(> a)`. Change the three rules at site 1 so each applies to both members of `R`, keeping each rule's own suffix:
   - the base rule: `position: relative; cursor: pointer;`;
   - the stretch: `… > a::after`;
   - the hover tint: `…:hover`. Keep `:not([data-rookery-no-bg])` on the window-link member. Backlinks rows never carry that attribute, so they need no such guard.

   Use `:is(...)` or repeat the selector, whichever reads more clearly.
2. Stop the row's own anchor from painting a second fill over the row's tint. Add a rule setting `background-color: transparent` on the direct anchor of any row in `R` while the ROW is hovered (`:is(R):hover > a`). It must be specific enough to beat site 2's `[data-rookery="footer"] a:not([href^="http"]):hover` and `[data-rookery="window"] a:not([href^="http"]):hover` (a link row nested inside a window body is the second case). Check both in the browser probe (step 4). Do not touch site 2 itself.
3. Rewrite the comment above site 1 so it describes the present: rows that name a place (a bottomed-out window's link row, and a page backlink) answer the pointer as a folded window's box does. Context rows and note backlinks are deliberately not included. Keep the existing sentence about `background-color` vs the `background` shorthand. Per the repo's CLAUDE.md: present tense, no "used to", no issue ids.
4. Extend `core/0.1.1/demo/rheo/geom.sh` in its existing probe style (inject a script, `chromium --headless=new … --dump-dom`, read `data-out`). At DPR 1, on `build/html/ideas/tag-hat.html`:
   (a) the Backlinks page row's computed `cursor` is `pointer`;
   (b) `document.elementFromPoint` at a point on that row 90% of the way across its width (right of the link text) resolves via `.closest('a')` to the row's own anchor;
   (c) the Context page row's `cursor` is NOT `pointer`, and the same 90% point on it does not resolve to an anchor, which shows Context is untouched.
   Print `FAIL: backlinkrow …` on failure. Keep `geom OK` as the single success line.

## Non-goals

- Do NOT change any `[data-rookery="window"]` rule or open/folded window behaviour. Clicking an open window's header must still fold it.
- Do NOT change Context rows or note backlinks.
- Do NOT edit `.marrow.typ` (the CSS keys off the `backlinks` container, so no marker is needed).
- Do NOT add JavaScript to core, or touch `core/0.1.0/` or the search package.

## Verify

Run from `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1`:

1. `just test` prints `units OK`.
2. `cd demo/rheo && just check` passes.
3. `cd demo/rheo && just geom` prints `geom OK`, with the new backlink-row check and every earlier check.
4. `cd demo/pure && just build` succeeds.

Touches: core/0.1.1/src/core.css, core/0.1.1/demo/rheo/geom.sh