---
id: rookery-adds-overlay-slips-cee44e7f
short-id: ce
title: Adds overlay slips
priority: 3
labels:
- feat-slipshow-overlay
deps:
- blocked-by:rookery-adds-a-stay-camera-action-b83ccce2
closed: true
---
**`#slip(over: true)` draws a slip ON TOP of the slip directly before it in the deck, in the same place, and the camera stays still when it appears. Going back takes it away again.**

This is for emphasis: bolding, colouring or circling parts of a slip you have just shown. You re-draw the whole slip with the change, and the new slip covers the old one exactly. Example: an overlay that re-renders the previous slip's equation with one phrase in gold.

Touches: slipshow/0.1.1/src/slip.typ, slipshow/0.1.1/src/tags.typ, slipshow/0.1.1/src/slipshow.typ, slipshow/0.1.1/src/slipshow.css, slipshow/0.1.1/src/slipshow.js, slipshow/0.1.1/test/units.typ, slipshow/0.1.1/test/panics.sh, slipshow/0.1.1/test/panic-over-first.typ, slipshow/0.1.1/test/panic-over-type.typ, slipshow/0.1.1/demo/rheo/content/explicit.typ, slipshow/0.1.1/demo/rheo/check.sh, slipshow/0.1.1/readme.md

**Depends on three earlier birds, all of which must already be in the tree. Check each, and stop and report if one is missing:**
- `#slip(join: true)` (rookery-joins-a-slip-to-the-one-above). Check: `rg -n 'is-joined' slipshow/0.1.1/src/tags.typ`. It puts the class `slip-join` on a section, and the CSS rule `.slip:has(+ .slip-join) { margin-bottom: 0; }` removes the gap above it.
- `#slip-lines` / `equation-band` (rookery-adds-slip-lines). Check: `rg -n 'equation-band' slipshow/0.1.1/src/lines.typ`.
- The `"stay"` camera action (rookery-adds-a-stay-camera-action). Check: `rg -n '"stay"' slipshow/0.1.1/src/camera.js slipshow/0.1.1/src/tags.typ`.

All paths are relative to the flight root. `slipshow/0.1.1` is unreleased: edit it in place.

**Locations (anchors run at filing).** Search with `rg -n -F '<anchor>' slipshow/0.1.1/src`.
- `src/slip.typ`: `#let slip(`. Add the param after `join: false,`, and pass it through the `slip-tags(` call, as `join` was.
- `src/tags.typ`: `#let slip-tags(`. Mirror how `join` is encoded (flat key, value `none`, only when true), and add the decoder beside `#let is-fullscreen(tags) = "slip-fullscreen" in tags`.
- `src/slipshow.typ`:
  - `#let _row-runs(` (line ~363) groups entries into runs of consecutive entries with the same row. It returns an array of runs, each run an array of `(i: i, e: e)` pairs.
  - The render loop, at anchor `for run in _row-runs(entries)` (line ~565), renders a lone unrowed pair bare with `render-section(run.first())`. Otherwise it wraps the run in `html.elem("div", attrs: attrs, ..)` with `class: "slip-row"`.
  - The paged branch, at anchor `if target() != "html" {` inside `#let slipshow(`, renders `entries` in order and returns. Find it with `rg -n -F 'if target() != "html" {' slipshow/0.1.1/src/slipshow.typ`. If there is more than one hit, use the one inside `#let slipshow(`.
- `src/slipshow.css`: `.slipshow-revealing .slip-row:not(:has(> .slip-revealed)) {` (line ~308) hides a row that has no revealed slip yet. Mirror it for the stack.
- `src/slipshow.js`: `return el.dataset.enter ?? rowEnter(el)` in `function actionFor(` (line ~130), and `function rowEnter(el)` (line ~139), which returns `"left"` for a non-first slip inside `.slip-row`. JS walks slips as one flat array in `data-index` order, so a wrapper div does not disturb navigation, just as `.slip-row` does not.
- `demo/rheo/content/explicit.typ` holds the `#slipshow(reveal: false, slips: (` array. After the earlier birds its last elements are `..slip-lines("lines", $ ... $),`, and `demo/rheo/check.sh` has `check_page explicit 6 all`.

**Decisions already made. Do not re-derive them.**
- `over:` is a `bool`, not a name. It means "over the slip directly before me". An explicit-array slip has no registry name to look one up by, and adjacency is required anyway. Encode it as the flat key `slip-over`, add the decoder `is-over(tags)`, and type-check it with a panic naming `over`.
- A STACK is a slip plus every consecutive `over: true` slip after it. An overlay after an overlay covers the same stack. An `over: true` entry with no slip before it in the deck panics: "@rookery/slipshow: a slip with `over: true` must follow the slip it covers".
- Build the stacks in a new `_stacks(entries)`, returning an array of stacks, each an array of `(i: i, e: e)` pairs with `i` the entry's index in `entries`. Call it near the top of `#slipshow`, BEFORE the `if target() != "html"` branch, so the panic fires in PDF builds and in `just test`. The paged branch still renders entries one after another.
- Rows group STACKS, not entries. Change `_row-runs` to take the stacks and use the row of each stack's first entry, and update the render loop so each run is an array of stacks. A stack of one pair renders as before with `render-section(pair)`. A longer stack renders as `html.elem("div", attrs: (class: "slip-stack"), { for pair in stack { render-section(pair) } })`. A lone unrowed stack is emitted without a row wrapper, as a lone slip is now. Update `_row-runs`'s comment to match.
- `data-index`/`id` stay per slip (`pair.i`).
- CSS, with ALL-CAPS-led block comments in the house style:
  ```css
  .slip-stack { display: grid; }
  .slip-stack > .slip { grid-area: 1 / 1; }
  .slipshow-revealing .slip-stack:not(:has(> .slip-revealed)) { display: none; }
  .slip:has(+ .slip-stack > .slip-join:first-child) { margin-bottom: 0; }
  ```
  The last rule is needed because a joined slip wrapped in a stack is no longer the next sibling of the slip it joins.
- An overlay is transparent unless it has a `background:`. Document it: give the overlay the same background as the slip it covers to hide that slip, or none to draw on top of it (a circle, an arrow).
- JS: add `function stackEnter(el)`, the twin of `rowEnter`, returning `"stay"` for a slip inside `.slip-stack` that is not the stack's first `.slip`, and `undefined` otherwise. The chain becomes `el.dataset.enter ?? stackEnter(el) ?? rowEnter(el) ?? deck.dataset.enter ?? "scroll"`. Going back needs nothing new: the reveal already removes `slip-revealed` from slips past the current one.

**Steps.**
1. `slip.typ` / `tags.typ`: add `over: false`, encode it, add `is-over`, and type-check it.
2. `slipshow.typ`: add `_stacks` with its panic, rework `_row-runs` and the render loop as decided, and keep `_slip-attrs` unchanged.
3. `slipshow.css`: add the four rules after the row rules.
4. `slipshow.js`: add `stackEnter` and put it in `actionFor`'s chain.
5. Tests: in `units.typ` add `#assert.eq(slip-tags(over: true), (slip: none, slip-over: none))`, copying the shape the `join` assertion uses. Add `test/panic-over-type.typ` (`#import "/src/lib.typ": slip-tags` then `#slip-tags(over: 1)`) with `expect_panic test/panic-over-type.typ "over"`. Add `test/panic-over-first.typ` (`#import "/src/lib.typ": slip, slipshow` then `#slipshow(slips: (slip(over: true)[x],))`) with `expect_panic test/panic-over-first.typ "must follow"`.
6. Demo: in `explicit.typ`, bind the lines equation once (`#let eq = $ "short" &-> "a" \ "much longer left side" &-> "b" $`) and use `eq` in the existing `slip-lines` call. Append `slip("lines-gold", over: true, { show "b": set text(fill: rgb("#c08000")); equation-band(eq, 1) }),` after it, and import `equation-band`. In `check.sh`, change `check_page explicit 6 all` to `check_page explicit 7 all`. Assert that `build/html/explicit.html` contains `class="slip-stack"`, and that the `lines-gold` section's id appears AFTER the `lines-line-2` id within that page. Copy the id shape from what the page actually emits.
7. readme: add `over` to `#slip`'s signature block and options table, and add a section `### Overlays — \`over: true\`` covering stacks, the transparency rule, the `stay` camera, and that a stack can sit in a row.

**Non-goals.** No name or id-based `over:`. No overlay of a slip that is not adjacent. No change to connectors (`edges:`). No fade or transition specific to overlays (the existing `transition:` applies as to any slip).

**VERIFY.** Run from `slipshow/0.1.1`:
- `just test` passes, with both new panics.
- `just test-js` passes.
- `just check` passes, with 7 slips on `explicit`, a `slip-stack`, and `lines-gold` after `lines-line-2`.
- `rg -n 'stackEnter' src/slipshow.js` prints at least 2 hits (the definition and its use).