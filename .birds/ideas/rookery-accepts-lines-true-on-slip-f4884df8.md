---
id: rookery-accepts-lines-true-on-slip-f4884df8
short-id: f4
title: 'Accepts lines: true on slip'
priority: 3
labels:
- feat-slipshow-lines-option
deps: []
closed: true
---
**`#slip(lines: true)[body]` reveals a slip a row at a time. Each row is its own slip, and every row after the first is flush against the one above. A body that is one block equation splits at its `\`s and keeps its `&` alignment across the rows. Any other body, such as ordinary prose, splits into paragraphs and list items. This replaces `#slip-lines`, which is removed.**

Touches: slipshow/0.1.1/src/slip.typ, slipshow/0.1.1/src/lines.typ, slipshow/0.1.1/src/tags.typ, slipshow/0.1.1/src/select.typ, slipshow/0.1.1/test/units.typ, slipshow/0.1.1/test/panics.sh, slipshow/0.1.1/test/panic-lines-equations.typ, slipshow/0.1.1/test/panic-lines-over.typ, slipshow/0.1.1/demo/rheo/content/explicit.typ, slipshow/0.1.1/demo/rheo/check.sh, slipshow/0.1.1/readme.md

All paths are relative to the flight root. `slipshow/0.1.1` is unreleased: edit it in place, do not bump, and removing `slip-lines` is allowed.

## What exists now (anchors run at filing)

Search with `rg -n -F '<anchor>' slipshow/0.1.1/src`.

- **`src/lines.typ`** defines four things:
  - `equation-rows(eq)`, which returns an array of row contents, split at `linebreak`.
  - `_band(eq, k)`, which clips row `k` out of the whole equation.
  - `equation-band(eq, k)`, which is `_band` wrapped in `html.frame` on HTML.
  - `slip-lines(name, eq, ..args)`, whose anchor is `#let slip-lines(`. It returns an array of slips named `name`, `name-line-2`, … with `join: k > 0`, and passes `title:` to the first row only.
- **`src/slip.typ`**: `#let slip(` takes named options (`fullscreen`, `join`, `over`, `background`, `enter`, `order`, `class`, `row`, `max-width`, `transition`, `tags`, `exclude-tags`, `display-frame`, `display-name`) plus `..args`. Its positional args are the id (none, a `str`, or a `label`) and the body. It builds `resolved-tags` through `slip-tags(`, emits `_slip-marker((title: .., level: .., tags: resolved-tags))`, then calls core's `idea(..)`.
- **`src/tags.typ`**: `#let ORDER-KEY = "slip-order"` (line ~41) and `#let order-of(tags) = tags.at(ORDER-KEY, default: none)` (line ~190). Valued keys are added in `slip-tags` with `out.insert(<KEY>, value)`. Copy how `row` is handled at `out.insert(ROW-KEY, row)`.
- **`src/select.typ`**:
  - `#let _resolve-slip-item(item, lookup) = {` turns ONE `slips:` array element into ONE entry. A content element becomes `(kind: "content", content: item, tags: slip-tags-of(item))`. `slip-tags-of` (`src/marker.typ`) finds the FIRST slip marker anywhere in the content.
  - The `"slip-order"` sort is `_sort-rows(..)`'s branch `} else if order == "slip-order" {`. It calls `_sort-pairs(rows.map(row => (key: order-of(row.tags-dict), row: row)), reverse)`, and `_sort-pairs` breaks ties at `.sorted(key: p => (p.key, p.row.id))`.
- **Demo**: `demo/rheo/content/explicit.typ` binds `#let eq = $ "short" &-> "a" \ "much longer left side" &-> "b" $`. It uses `..slip-lines("lines", eq),` in its `slips:` array, followed by the overlay `slip("lines-gold", over: true, { … equation-band(eq, 1) })`. `demo/rheo/check.sh` has `check_page explicit 7 all` and `deck_chrome explicit 7`, asserts `class="slip-stack"`, and asserts that `id="idea:lines-gold"` comes after `id="idea:lines-line-2"`.
- `test/panic-lines-equations.typ` calls `slip-lines("x", [not math])` and is registered in `panics.sh` with the substring `"one equation"`.

## Decisions already made. Do not re-derive them.

1. **`slip-rows(body)` is public, in `lines.typ`.** It returns the rows of a body as an array of content:
   - **An equation.** If the body, ignoring `space`/`parbreak` children, is exactly one `math.equation` with `block: true`, return `range(n).map(k => equation-band(eq, k))`, with `n = equation-rows(eq).len()`. A body that IS a block equation (not a sequence) counts too.
   - **Anything else.** Walk the body's `children` (a body that is not a sequence is a single row). A `parbreak` ends the current row. Each `list.item` or `enum.item` child is a row of its own. Each `enum.item` gets an explicit number, so a lone item in its own slip does not restart at 1: rebuild it as `enum.item(n, it.body)` with `n` its 1-based position in its run of consecutive enum items. If the item already has a `number`, keep that number and continue counting from it. A `list`/`enum` element given explicitly (`#list(..)`) splits into its `children` the same way. A row that is only `space`/`parbreak` is dropped.
   - A body that yields one row is legal and makes one slip.
2. **`#slip` gains `lines: false` and `wrap: it => it`.**
   - `wrap` is applied to every slip's body, lines or not. That is the hook for styling that must travel INSIDE the body: a deck page re-renders a queried slip from the registry, so styles set around the `#slip` call do not reach that copy.
   - With `lines: true`, `#slip` returns the joined sequence of one slip per row, built by the existing single-slip path. Do this by moving today's body into an internal `_slip-one(..)` and having `slip` dispatch to it.
   - Row ids: a `str` id `x` gives `x`, `x-line-2`, `x-line-3`, …. A `label` id gives `str(label)` the same way, as strings. No id gives every row its own automatic id.
   - Row `k > 0` is `join: true`. Row 0 keeps the caller's `join:`.
   - `title:` goes to row 0 only. Every other option goes to every row.
   - Each row carries a new VALUED tag `slip-line: k + 1`: add `#let LINE-KEY = "slip-line"`, `#let line-of(tags) = tags.at(LINE-KEY, default: none)`, and a `line:` parameter on `slip-tags`, an int ≥ 1 or none, type-checked.
   - `lines: true` with `over: true` panics: "@rookery/slipshow: a slip cannot be both `lines: true` and `over: true`".
   - `lines` must be a bool: copy `join`'s assert.
3. **Rows sharing an `order:` stay in row order.** In the `"slip-order"` branch, the key becomes `(order, line-of(tags) or 0)` when the order is not none, and stays `none` when it is. This matters because the id tie-break alone sorts `x-line-10` before `x-line-2`.
4. **A `slips:` element holding several slips becomes several entries.** In `_resolve-slip-item`'s content branch, if `item` is a sequence holding two or more slip markers (search for `metadata` children whose value is a dictionary containing the key `_SLIP-META`, exported by `marker.typ`), split its children into groups. Each group starts at a marker and runs to just before the next one, and becomes its own `(kind: "content", content: group.join(), tags: slip-tags-of(group.join()))` entry. Return an ARRAY of entries from that branch (a one-element array for an ordinary item), and flatten at the caller, `resolve-slips`. Find the call with `rg -n '_resolve-slip-item\(' slipshow/0.1.1/src`. The name branch keeps returning one entry: wrap it in an array.
5. **Remove `slip-lines`.** `equation-rows` and `equation-band` stay public.

## Steps

1. Implement decisions 1–5.
2. Tests:
   - In `units.typ`, inside `#context`:
     - `slip-rows($ a &= b \ c &= d $).len() == 2`
     - `slip-rows([One.\n\nTwo.\n\nThree.]).len() == 3`. Write the body as real markup with blank lines, not `\n` escapes.
     - A body of `[Intro.\n\n+ a\n+ b\n+ c]` gives 4 rows, and the 4th row contains an `enum.item` with `number: 3`.
     - `slip-tags(line: 2)` contains `slip-line: 2`.
     - `_sort-rows` on two fake rows with `(id: "x-line-10", tags-dict: (slip-order: 1, slip-line: 10))` and `(id: "x-line-2", tags-dict: (slip-order: 1, slip-line: 2))`, under `"slip-order"`, puts `x-line-2` first. Import `_sort-rows` explicitly if needed, and check what other fields a row needs by reading `_sort-pairs`.
   - Rewrite `test/panic-lines-equations.typ` as a `lines`-type panic: `#slip(lines: "yes")[x]`, substring `"lines"`.
   - Add `test/panic-lines-over.typ`: `#slip(lines: true, over: true)[a\n\nb]`, substring `"both"`. Register both in `panics.sh`.
3. Demo, `explicit.typ`:
   - Replace `..slip-lines("lines", eq),` with `slip("lines", lines: true, eq),`.
   - Append a prose slip `slip("prose", lines: true)[First paragraph.\n\nSecond paragraph.\n\n+ one\n+ two]`, written as real markup over several lines. It is 4 rows. Put it after the `lines-gold` overlay, so the overlay still directly follows `lines-line-2`.
   - Update the import: drop `slip-lines`.
   - In `check.sh`, change both `7`s to `11` (`check_page explicit 11 all` and `deck_chrome explicit 11`). Keep the `lines-gold`-after-`lines-line-2` assertion, and add a presence check for `id="idea:prose-line-4"`.
4. readme: replace the `#slip-lines` section with `### \`lines: true\` — a slip a row at a time`. Cover the two splitting rules, ids, `join`, `title`, `wrap:`, `slip-line` ordering, the `over` exclusion, and `slip-rows`. Add `lines` and `wrap` to `#slip`'s signature block and options table, and `slip-line` to the tag-surface table.

## Non-goals

No change to the camera, the JS, the CSS, `over:`, `join:`, or `equation-band`'s drawing. No sentence-level splitting. No splitting of tables, figures, or nested lists beyond their top-level items.

## VERIFY

Run from `slipshow/0.1.1`:
- `just test` passes, including the new units and both panics.
- `just test-js` passes.
- `just check` passes, with 11 slips on `explicit`, `prose-line-4` present, and `lines-gold` after `lines-line-2`.
- `rg -n 'slip-lines' src readme.md demo` prints nothing.