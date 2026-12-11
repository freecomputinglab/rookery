---
id: rookery-joins-a-slip-to-the-one-above-da763e84
short-id: da7
title: Joins a slip to the one above
priority: 3
labels:
- feat-slipshow-join
deps: []
closed: true
---
**`#slip(join: true)` draws a slip flush against the slip above it, with no gap, so two slips read as one slip that fills in.**

The gap between two slips is `.slip`'s `margin-bottom: var(--slip-gap, 0)` in `slipshow.css`. A deck that sets `--slip-gap` (waterline sets `1rem`) gets that gap above every slip. A joined slip takes it away for the one slip that asks.

Touches: slipshow/0.1.1/src/slip.typ, slipshow/0.1.1/src/tags.typ, slipshow/0.1.1/src/slipshow.typ, slipshow/0.1.1/src/slipshow.css, slipshow/0.1.1/test/units.typ, slipshow/0.1.1/test/panics.sh, slipshow/0.1.1/test/panic-join-type.typ, slipshow/0.1.1/demo/rheo/content/explicit.typ, slipshow/0.1.1/demo/rheo/check.sh, slipshow/0.1.1/readme.md

All paths are relative to the flight root. `slipshow/0.1.1` is unreleased: edit it in place and do not run `just bump`.

**Locations (anchors run at filing; each gave one hit).** Search with `rg -n -F '<anchor>' slipshow/0.1.1`.
- `#slip`'s signature in `src/slip.typ`: anchor `  fullscreen: false,`, in `#let slip(` (line 24). Its call `slip-tags(` is at anchor `let resolved-tags = _merge-base-tags(SLIP-KEY, slip-tags(` (line 62), passing each option by name.
- The encoder in `src/tags.typ`: `#let slip-tags(` (line 77). Fullscreen is encoded as a FLAT key at anchor `if fullscreen == true { out.insert("slip-fullscreen", none) }` (line 94), and decoded at `#let is-fullscreen(tags) = "slip-fullscreen" in tags` (line 167).
- The section's class list in `src/slipshow.typ`: `#let _slip-attrs(` (line 329). Fullscreen's class is added at anchor `..if is-fullscreen(e.tags) { ("slip-fullscreen",) } else { () },` (line 334).
- The gap in `src/slipshow.css`: anchor `margin-bottom: var(--slip-gap, 0);`, in the `.slip {` rule (line 138).
- Tests: `test/units.typ` (plain `#assert.eq(slip-tags(..), ..)` lines) and `test/panics.sh` (`expect_panic test/<file>.typ "<substring>"` lines, e.g. anchor `expect_panic test/panic-row-type.typ "row"`).
- The demo: `demo/rheo/content/explicit.typ`, anchor `slip("centered", enter: "center")[`, the last slip in its `#slipshow(reveal: false, slips: (` array. `demo/rheo/check.sh` asserts its slip count at anchor `check_page explicit 3 all`.
- The readme: heading `## \`#slip\` — a slide is a note` (line 68), with the signature code block and options table below it; and heading `A slip's own spacing` (line ~739).
If an anchor prints nothing, widen the search to the flight root. If it is still missing, report the miss; do not guess.

**Decisions already made. Do not re-derive them.**
- Mirror `fullscreen` exactly. It is a `bool` parameter `join: false` on `#slip`, type-checked in `slip-tags` with a panic naming the bad value. It is encoded as the flat key `slip-join` (value `none`) only when `true`, decoded by a new `is-joined(tags)`, and emitted as the class `slip-join` on the `<section>` by `_slip-attrs`.
- In CSS, the gap removed is the PREVIOUS slip's `margin-bottom`, because that is where the gap lives: `.slip:has(+ .slip-join) { margin-bottom: 0; }`, placed right after the `.slip {` rule, with an ALL-CAPS-led block comment as the neighbouring rules have. Write `margin-bottom: 0`, not `--slip-gap: 0`: a consuming site sets `--slip-gap` on its own, more specific selector, and that would beat the variable but cannot beat this declaration.
- A `.slip-join` slip that is still hidden by the progressive reveal (`display: none`) still matches `+`, so the slip above loses its gap one step early. That gap sits above nothing visible, so it is harmless and expected. Do not add JS for it.
- Comment style: a comment describes the code as it stands, with no history.

**Steps.**
1. `src/slip.typ`: add `join: false,` after `fullscreen: false,` in the signature, and pass `join: join,` into the `slip-tags(` call.
2. `src/tags.typ`: add a `join: false` parameter to `slip-tags`. Assert `type(join) == bool` with message "@rookery/slipshow: `join` must be a bool — got " + repr(join), matching the house panic wording. Insert `"slip-join"` when true, and add `#let is-joined(tags) = "slip-join" in tags` beside `is-fullscreen`.
3. `src/slipshow.typ` `_slip-attrs`: add `..if is-joined(e.tags) { ("slip-join",) } else { () },` after the fullscreen line.
4. `src/slipshow.css`: add the rule from the decisions.
5. `test/units.typ`: add `#assert.eq(slip-tags(join: true), (slip: none, slip-join: none))` and `#assert.eq(slip-tags(join: false), (slip: none))`. If `slip-tags()` alone does not return `(slip: none)`, copy the shape of the existing assertions instead.
6. `test/panic-join-type.typ`: `#import "/src/lib.typ": slip-tags` then `#slip-tags(join: "yes")`. Register it in `test/panics.sh` with `expect_panic test/panic-join-type.typ "join"`.
7. Demo: add `slip("joined", join: true)[Flush against the slip above: no gap between them.]` as the last element of `explicit.typ`'s array, and change `check_page explicit 3 all` to `check_page explicit 4 all`. In `check.sh`, after the `check_page` lines, assert that `build/html/explicit.html` contains `slip-join` (copy how the script already greps a page and fails).
8. readme: add `join` to the signature block and the options table ("`bool` | `false` | tags the note `slip-join`; the stylesheet removes the gap between this slip and the one above it"). Add a sentence under "A slip's own spacing" saying that `join:` overrides `--slip-gap` for one pair of slips.

**Non-goals.** Do not change `--slip-gap`'s default, the reveal JS, rows (`.slip-row`), or any other option. Do not add a waterline-specific class.

**VERIFY.** Run from `slipshow/0.1.1`:
- `just test` passes, including the new panic.
- `just check` passes. It builds, then runs `demo/rheo/check.sh`, which now requires 4 slips on `explicit` and the `slip-join` class.
- `rg -n 'slip-join' src/slipshow.css src/slipshow.typ src/tags.typ` prints at least one hit in each file.