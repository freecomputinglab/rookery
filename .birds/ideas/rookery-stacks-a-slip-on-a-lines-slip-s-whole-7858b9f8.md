---
id: rookery-stacks-a-slip-on-a-lines-slip-s-whole-7858b9f8
short-id: '785'
title: Stacks a slip on a lines slip's whole group
priority: 3
labels:
- feat-slipshow-line-groups
deps: []
closed: true
---
**An `over: true` or `replace: true` slip that follows a `lines: true` slip covers ALL of that slip's rows, not just its last row.** An overlay is pinned over the whole group of rows, and a replacement hides the whole group and takes its place. Either way it is still one reveal step. Rows with nothing stacked on them render exactly as they do now.

Touches: slipshow/0.1.1/src/slipshow.typ, slipshow/0.1.1/src/slipshow.css, slipshow/0.1.1/src/slipshow.js, slipshow/0.1.1/test/units.typ, slipshow/0.1.1/demo/rheo/content/explicit.typ, slipshow/0.1.1/demo/rheo/check.sh, slipshow/0.1.1/readme.md

All paths are relative to the flight root. `slipshow/0.1.1` is unreleased: edit it in place.

## What exists now (anchors run at filing)

Search with `rg -n -F '<anchor>' slipshow/0.1.1/src`.

**A `lines: true` slip** (`src/slip.typ`) is emitted as N consecutive slips, one per row:
- Each row carries the valued tag `slip-line: k` (k = 1..N), read with `line-of(tags)` (`#let line-of` in `src/tags.typ`).
- Rows 2..N carry `slip-join` (`is-joined(tags)`).
- Ids are `<id>`, `<id>-line-2`, ….

**Stacks** (`src/slipshow.typ`):
- `#let _stacks(entries) = {` groups entries into stacks: a slip plus every consecutive entry with `is-over(e.tags) or is-replace(e.tags)`. Each stack is an array of `(i: i, e: e)` pairs, and an over/replace entry with no stack before it panics with a message containing "must follow".
- `_row-runs(stacks)` groups stacks into rows by the first entry's row.
- In the render loop, `let render-stack(stack) = if stack.len() == 1 {` renders one pair bare with `render-section(pair)`, and otherwise renders `html.elem("div", attrs: (class: "slip-stack"), { for pair in stack { render-section(pair) } })`.

**CSS** (`src/slipshow.css`). Every `.slip-stack` rule, found with `rg -n -F '.slip-stack' slipshow/0.1.1/src/slipshow.css`, assumes a stack's children are all `.slip` sections:
- `.slip-stack > .slip + .slip`: absolute, `inset: 0`. This pins the overlays.
- `.slip-stack > .slip.slip-replace`: back in flow.
- `.slipshow-revealing .slip-stack > .slip:has(~ .slip-replace.slip-revealed)`: `display: none`. This is the replacement hiding what it replaces.
- `.slip-stack > .slip { isolation: isolate; }`
- `.slip-row > .slip-stack`
- `.slipshow-revealing .slip-stack:not(:has(> .slip-revealed))`: hides a stack none of whose slips is revealed yet.
- `.slip:has(+ .slip-stack > .slip-join:first-child)`
- `.slip-stack:has(+ .slip-join) > .slip`
- The row-hiding rule `.slipshow-revealing .slip-row:not(:has(> .slip-revealed, > .slip-stack > .slip-revealed))`.

**JS** (`src/slipshow.js`): `function stackEnter(el)` returns `"stay"` for any slip inside `.slip-stack` that is not the stack's first `.slip` (`stack.querySelector(".slip") !== el`).

**Demo** (`demo/rheo/content/explicit.typ`):
- `#let eq = $ "short" &-> "a" \ "much longer left side" &-> "b" $` is used by `slip("lines", lines: true, eq),`.
- That is followed by the overlay `slip("lines-gold", over: true, { show "b": set text(fill: rgb("#c08000")); equation-band(eq, 1) }),` and then `slip("lines-replaced", replace: true)[…]`.
- `demo/rheo/check.sh` has `check_page explicit 12 all` and `deck_chrome explicit 12`, asserts `class="slip-stack"`, asserts `lines-gold` comes after `lines-line-2`, and asserts `class="slip slip-replace"`.

## Decisions already made. Do not re-derive them.

1. **A GROUP is the rows of one `lines: true` slip.** That is an entry with `line-of(tags) == 1` plus every immediately following entry whose `line-of` is exactly one more than the previous entry's and which `is-joined`. An ordinary slip is a group of one. Add `_groups(entries)`, returning arrays of `(i: i, e: e)` pairs.
2. **A stack is a base group plus its over/replace entries.** `_stacks` builds on `_groups`: a group whose first entry is over/replace attaches to the previous stack, and the panic is kept. An over/replace entry can never itself be part of a multi-row group, because `#slip` refuses `lines` with `over`/`replace`. Represent a stack as `(base: <array of pairs>, layers: <array of pairs>)`. Update `_row-runs` (it reads the row of `stack.base.first().e`) and every other use of a stack, including the two `_row-runs(_stacks(entries))` call sites in `test/units.typ`.
3. **Rendering.**
   - A stack with no layers renders its base bare, with each row a direct `section`, exactly as today. This is what keeps an uncovered `lines: true` slip unchanged.
   - A stack with layers renders `div.slip-stack`. Its FIRST child is the base: the base's one section if the base has one entry, else `html.elem("div", attrs: (class: "slip-group"), {rows})`. The layer sections follow as siblings.
4. **CSS: a stack's base is its first child, whatever element that is.** Rewrite the stack rules in those terms, keeping each rule's purpose and its block comment, updated:
   - Pin the layers: `.slip-stack > .slip:not(:first-child):not(.slip-replace) { position: absolute; inset: 0; }`.
   - `.slip-stack > .slip.slip-replace` stays in flow.
   - The replacement hides: `.slipshow-revealing .slip-stack > :has(~ .slip-replace.slip-revealed) { display: none; }`. Its `~` reaches the base group too.
   - `.slip-stack > * { isolation: isolate; }`
   - A stack is hidden while none of its slips is revealed: `.slipshow-revealing .slip-stack:not(:has(.slip-revealed))`.
   - Add `.slipshow-revealing .slip-group:not(:has(> .slip-revealed)) { display: none; }` for symmetry with rows.
   - Joining INTO a stack: `.slip:has(+ .slip-stack > .slip-join:first-child, + .slip-stack > .slip-group:first-child > .slip-join:first-child) { margin-bottom: 0; }`.
   - Joining AFTER a stack: `.slip-stack:has(+ .slip-join) > *, .slip-stack:has(+ .slip-join) > .slip-group > .slip:last-child { margin-bottom: 0; }`.
   - Rows inside a group join each other with the existing `.slip:has(+ .slip-join)` rule, unchanged. They are still siblings.
   - The row-hiding rule's inner `:has` becomes `> .slip-revealed, > .slip-stack .slip-revealed`.
5. **JS.** `stackEnter(el)` returns `"stay"` only for a slip that is a DIRECT child of a `.slip-stack` and is not its first element child: `const stack = el.parentElement; return stack && stack.classList.contains("slip-stack") && stack.firstElementChild !== el ? "stay" : undefined;`. Rows inside a group keep their ordinary entering, since they are revealed one by one before any layer.
6. Comments describe the code as it stands. Keep the file's ALL-CAPS-led block-comment style in the CSS.

## Steps

1. Implement decisions 1–5.
2. `units.typ`: fix the `_row-runs(_stacks(..))` call sites for the new stack shape. Add one assertion: for entries resolved from `slip("g", lines: true, $ a \ b \ c $)` followed by `slip("g-over", over: true)[x]`, `_stacks(..)` gives one stack whose base has 3 pairs and whose layers have 1 pair. Build the entries with `resolve-slips(slips: (..))`, as the existing `lines: true` unit already does.
3. Demo: change the `lines-gold` body to `{ show "b": set text(fill: rgb("#c08000")); slip-rows(eq).join() }`, so it draws BOTH rows to match the group it now covers. Import `slip-rows`, and drop `equation-band` from the import if it is now unused. In `check.sh`, keep every existing assertion, and add one that `build/html/explicit.html` contains `class="slip-group"`.
4. readme: in the Overlays and Replacements sections, say that a slip stacked after a `lines: true` slip covers all its rows, and that `slip-rows(body).join()` re-draws them for an overlay.

## Non-goals

No change to `#slip`, `slip-rows`, `equation-band`, tags, ordering, or the reveal controller beyond `stackEnter`. No grouping of anything other than `lines: true` rows.

## VERIFY

Run from `slipshow/0.1.1`:
- `just test` passes.
- `just test-js` passes.
- `just check` passes, including the new `slip-group` assertion.
- `rg -n -F '.slip-stack > .slip + .slip' src/slipshow.css` prints nothing.