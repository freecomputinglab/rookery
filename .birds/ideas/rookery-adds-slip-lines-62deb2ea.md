---
id: rookery-adds-slip-lines-62deb2ea
short-id: 62d
title: Adds slip-lines
priority: 3
labels:
- feat-slipshow-lines
deps:
- blocked-by:rookery-joins-a-slip-to-the-one-above-da763e84
closed: true
---
**`#slip-lines` turns one multi-line equation into one slip per row, each row joined to the one above, so a block of math is revealed row by row and its `&` alignment holds across the slips.**

Typst aligns `&` only inside one equation, so separate slips cannot line up their arrows. The fix is to keep ONE equation and draw each row as its own band of it. Each slip shows the whole equation clipped vertically to its row, so every slip has the same width and the same columns. This has been prototyped and checked: the code under "The band" is that prototype, which renders correctly in Typst 0.15.1 (PDF) and inside `html.frame` (HTML) on the waterline site.

Touches: slipshow/0.1.1/src/lines.typ, slipshow/0.1.1/src/lib.typ, slipshow/0.1.1/test/units.typ, slipshow/0.1.1/test/panics.sh, slipshow/0.1.1/test/panic-lines-equations.typ, slipshow/0.1.1/demo/rheo/content/explicit.typ, slipshow/0.1.1/demo/rheo/check.sh, slipshow/0.1.1/readme.md

**Depends on rookery-joins-a-slip-to-the-one-above (`#slip(join: true)`), which must already be in the tree.** It adds a `join: false` bool parameter to `#slip` that puts the class `slip-join` on the slip's `<section>`, and the stylesheet then removes the gap above that slip. Check with `rg -n 'join: false' slipshow/0.1.1/src/slip.typ`. If that finds nothing, stop and report.

All paths are relative to the flight root. `slipshow/0.1.1` is unreleased: edit it in place.

**Locations (anchors run at filing).** Search with `rg -n -F '<anchor>' slipshow/0.1.1`.
- `src/lib.typ` imports each module with `*`: anchor `#import "slipshow.typ": *` (line 17). There is no export list.
- `test/units.typ` begins `#import "/src/lib.typ": *` and is compiled to PDF by `just test` (`typst compile --features html --root . --format pdf test/units.typ /dev/null`), so `context` and `measure` work in it.
- `test/panics.sh`: `expect_panic test/<file>.typ "<substring>"` lines, e.g. `expect_panic test/panic-row-type.typ "row"`.
- `demo/rheo/content/explicit.typ`: the `#slipshow(reveal: false, slips: (` array. After the join bird it holds 4 slips, and `demo/rheo/check.sh` has `check_page explicit 4 all`.
- The readme heading `## \`#slip\` — a slide is a note` (line 68). Add the new section after that section and before `## \`#slipshow\` — the deck container`.

**The band (put this in a new `src/lines.typ`, with these names).**
```typst
#import "slip.typ": slip

// The rows of a multi-line equation, split at its `\`s.
#let equation-rows(eq) = {
  let kids = if eq.body.func() == [].func() { eq.body.children } else { (eq.body,) }
  let rows = ((),)
  for k in kids { if k.func() == linebreak { rows.push(()) } else { rows.last().push(k) } }
  rows.filter(r => r.len() > 0).map(r => r.join())
}

#let _band(eq, k) = context {
  let rows = equation-rows(eq)
  let n = rows.len()
  let size(m) = measure(box(math.equation(block: true, rows.slice(0, m).intersperse(linebreak()).join())))
  let gap = if n < 2 { 0pt } else {
    size(2).height - size(1).height - measure(box(math.equation(block: true, rows.at(1)))).height
  }
  let top = if k == 0 { 0pt } else { size(k).height + gap / 2 }
  let bottom = if k == n - 1 { size(n).height } else { size(k + 1).height + gap / 2 }
  block(width: size(n).width, height: bottom - top, clip: true, move(dy: -top, box(eq)))
}

// Row `k` of `eq`, drawn as its band of the whole equation, so it keeps the
// columns its `&`s have among the other rows. In HTML it is a frame, since
// only paged layout can clip.
#let equation-band(eq, k) = context if target() == "html" { html.frame(_band(eq, k)) } else { _band(eq, k) }
```
A band runs halfway into the gap on each side, so the bands of consecutive rows meet with nothing cut. Do not "simplify" `box(...)` away: `measure` of a bare block equation reports the full available width, not the equation's own width.

**Steps.**
1. Create `src/lines.typ` with the code above. Add `slip-lines`:
   ```typst
   #let slip-lines(name, eq, ..args) = {
     assert(type(name) == str, message: "@rookery/slipshow: `slip-lines` takes a string name first — got " + repr(name))
     assert(type(eq) == content and eq.func() == math.equation,
       message: "@rookery/slipshow: `slip-lines` takes one equation — got " + repr(eq))
     assert("order" not in args.named(),
       message: "@rookery/slipshow: `slip-lines` takes no `order:` — its rows would share it")
     range(equation-rows(eq).len()).map(k => slip(
       if k == 0 { name } else { name + "-line-" + str(k + 1) },
       join: k > 0,
       ..args,
       equation-band(eq, k),
     ))
   }
   ```
   It returns an ARRAY of slips: spread it into an explicit deck with `slips: (..slip-lines("x", $..$),)`, or write `#slip-lines(..).join()` on a page a queried deck reads from. Other named args (`background:`, `tags:`, `title:`) go to every row. A `title:` would then repeat on every row, so document that rows after the first should not carry one, and pass `title:` to the first row only: strip `title` from `args` for `k > 0`.
2. `src/lib.typ`: add `#import "lines.typ": *` after the `slip.typ` import.
3. `test/units.typ`: add assertions. Inside `#context`, use `assert.eq(equation-rows($ a &= b \ c &= d \ e &= f $).len(), 3)` and `assert.eq(equation-rows($ x = y $).len(), 1)`. Also check that the bands tile the equation: for `let eq = $ a &= b \ sum_(i=0)^n c &= d $`, the sum of `measure(_band(eq, k)).height` over its rows is within `0.01pt` of `measure(box(eq)).height`, and every band's width equals `measure(box(eq)).width`. Import `_band` explicitly if the `*` import does not expose an underscore name.
4. `test/panic-lines-equations.typ`: `#import "/src/lib.typ": slip-lines` then `#slip-lines("x", [not math])`. Register it in `panics.sh` with `expect_panic test/panic-lines-equations.typ "one equation"`.
5. Demo: in `explicit.typ`, append `..slip-lines("lines", $ "short" &-> "a" \ "much longer left side" &-> "b" $),` to the array, and import `slip-lines` beside `slip, slipshow`. In `check.sh`, change `check_page explicit 4 all` to `check_page explicit 6 all`, and assert that `build/html/explicit.html` contains `id="slip-lines-line-2"` or whatever id shape the page's sections actually carry for a named slip. Read one existing named slip's `id=` in the built page first, e.g. `rg -o 'id="slip-[^"]*centered[^"]*"' demo/rheo/build/html/explicit.html`, and copy its shape.
6. readme: add a section `### \`#slip-lines\` — a block of math, a row at a time`. It should give the signature, the two ways to place the array, the id scheme (`<name>`, `<name>-line-2`, …), say that rows after the first are `join: true`, explain that alignment holds because each row is a band of the one equation, and state the limits: exactly one equation; `order:` refused; band edges assume even row spacing. Also mention `equation-rows` and `equation-band` as public, for a caller building its own slips.

**Non-goals.** Do not change `#slip`, `#slipshow`, the CSS or the JS. Do not parse equations inside a slip's own body. Do not give `slip-lines` a `separator:` or a per-row argument list.

**VERIFY.** Run from `slipshow/0.1.1`:
- `just test` passes, including the band tiling assertion and the new panic.
- `just check` passes, with 6 slips on `explicit` and the second row's id present.
- `rg -n 'slip-join' demo/rheo/build/html/explicit.html` prints at least 2 hits: the join bird's demo slip and the lines' second row.