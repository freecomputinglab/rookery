---
id: rookery-renames-slip-lines-to-steps-929a1004
short-id: '92'
title: Renames slip lines to steps
priority: 3
labels:
- feat-slipshow-steps
deps: []
closed: true
---
**`#slip(lines: true)` becomes `#slip(steps: true)`, and every name built on "line" for that feature becomes "step": the `slip-line` tag becomes `slip-step`, the row ids `<id>-line-<n>` become `<id>-step-<n>`, and the internal `line:` / `LINE-KEY` / `line-of` names follow. Behaviour does not change at all. This is a pure rename. A follow-up bird adds `steps: <heading selector>` on top of it.**

Touches: slipshow/0.1.1/src/slip.typ, slipshow/0.1.1/src/tags.typ, slipshow/0.1.1/src/select.typ, slipshow/0.1.1/src/slipshow.typ, slipshow/0.1.1/src/lines.typ, slipshow/0.1.1/src/slipshow.css, slipshow/0.1.1/test/units.typ, slipshow/0.1.1/test/panics.sh, slipshow/0.1.1/test/panic-lines-equations.typ, slipshow/0.1.1/test/panic-lines-over.typ, slipshow/0.1.1/test/panic-steps-type.typ, slipshow/0.1.1/test/panic-steps-over.typ, slipshow/0.1.1/test/panic-lines-renamed.typ, slipshow/0.1.1/demo/rheo/content/explicit.typ, slipshow/0.1.1/demo/rheo/check.sh, slipshow/0.1.1/readme.md

All paths are relative to the flight root. `slipshow/0.1.1` is unreleased: edit it in place, do not bump its version, and breaking the old names is allowed. The only known consumer outside this repository (the waterline site) is migrated by its own follow-up there.

## Why

"Lines" was the wrong word once a body could be split by something other than an equation's `\`. The operator chose `steps` for the parameter, and asked that the tag and the ids follow so one word names the feature everywhere.

## The full rename table

| Old | New | Kind |
|---|---|---|
| `lines:` parameter of `#slip` | `steps:` | public |
| `"slip-line"` tag key | `"slip-step"` | public (CSS and consumers read it) |
| `<id>-line-<n>` row ids | `<id>-step-<n>` | public |
| `LINE-KEY` | `STEP-KEY` | exported via `tags.typ: *` |
| `line-of(tags)` | `step-of(tags)` | exported via `tags.typ: *` |
| `slip-tags(line: ..)` parameter | `slip-tags(step: ..)` | exported |
| `_slip-one(line: ..)` parameter | `_slip-one(step: ..)` | private |
| any prose or comment saying `lines: true` | `steps: true` | docs |

**Keep these names unchanged** (non-goals): the file `src/lines.typ`, the functions `slip-rows`, `equation-rows`, `equation-band`, the CSS class `slip-group`, and the demo's own slip ids `"lines"`, `"lines-gold"`, `"prose"` (so the demo's second row becomes `lines-step-2`, not `steps-step-2`).

## Sites (anchors run at filing; search from the flight root)

Every anchor below was run with `rg -n -F '<anchor>' slipshow/0.1.1` and hit exactly once unless noted. Line numbers are hints only.

1. `src/slip.typ`, function `slip` — anchor `#let slip(lines: false` (line 110). The function asserts `type(lines) == bool` with message "`lines` must be a bool", and two more assert messages mention `lines: true` (lines 119, 124). Row ids are built at anchor `id + "-line-" + str(k + 1)` (line 131), and each row gets `line: k + 1` (line 134). The comment above the function (line 107) says "`lines: true`".
2. `src/slip.typ`, function `_slip-one` — its parameter `line: none` (line 36) and the forwarding `line: line,` (line 81). Rename both to `step`.
3. `src/tags.typ` — anchor `#let LINE-KEY = "slip-line"` (line 48), with a comment above it naming `#slip(lines: true)`. `slip-tags` takes `line: none` (line 93) and validates it at anchor `` `line` must be an integer `` (line 184), then `out.insert(LINE-KEY, line)` (line 186). Anchor `#let line-of(tags)` (line 215).
4. `src/select.typ` — `let l = line-of(row.tags-dict)` (line 166) and comments at lines 162–163 (`lines: true`, `x-line-10` / `x-line-2`) and 314.
5. `src/slipshow.typ` — `let k = line-of(e.tags)` (line 368); comments at lines 359 and 384 say `lines: true`.
6. `src/lines.typ` — the comment above `#let slip-rows(body)` (line 39) says `#slip(lines: true)`.
7. `src/slipshow.css` — two selectors contain `data-rookery-tags~="slip-line"` (lines 348 and 353; `rg -n -F 'slip-line' slipshow/0.1.1/src` shows both), and the comment above them says `lines: true`.
8. `test/units.typ` — `slip-tags(line: 2).at("slip-line")` (line 444); the `line-rows` fixture with ids `x-line-10` / `x-line-2` and `slip-line:` keys (lines 448–449); `slip("m", lines: true)` (line 454); `.at("slip-line")` (line 461); `slip("g", lines: true, ...)` (line 467); comments at 453 and 464.
9. `test/panic-lines-equations.typ` contains `#slip(lines: "yes")[x]` — despite its name it tests the bool type check. `test/panic-lines-over.typ` contains `#slip(lines: true, over: true)`. `test/panics.sh` runs them at anchor `expect_panic test/panic-lines-equations.typ "lines"` and the line after it, `expect_panic test/panic-lines-over.typ "both"`.
10. `demo/rheo/content/explicit.typ` — `slip("lines", lines: true, eq)` (line 35) and `slip("prose", lines: true)[` (line 46).
11. `demo/rheo/check.sh` — greps for `id="idea:lines-line-2"` (lines 52 and 58), `id="idea:prose-line-4"` (line 54), and note texts mentioning `lines: true` and `lines-line-2` (lines 53, 61).
12. `readme.md` — the signature block (`lines: false,` at line 82), the options table row starting `` | `lines` | `bool` | `` (line 110) and the `wrap` row after it that links to "`lines: true`", the section heading `` ### `lines: true` — a slip a row at a time `` (line 185) and its body (ids sentence at line 204 names `<id>-line-2` and the `slip-line` tag), the overlay/replace paragraphs at lines 206, 219, 226, 234, 243, and the tag table row `` | `slip-line` | `` (line 686).

If an anchor is missing, widen the search to `slipshow/0.1.1` with plain `rg -n 'line'`; if the site is genuinely gone, report the miss rather than recreate anything.

## Steps

1. Apply the rename table to every site above. Keep `steps` as a **bool** in this bird: the assert becomes `type(steps) == bool` with message `` "@rookery/slipshow: `steps` must be a bool — got " + repr(steps) ``. The follow-up bird widens it.
2. In `slip`, before anything else, reject the old name so a stale call fails loudly instead of leaking `lines:` into `..args`:
   ```typst
   assert(
     "lines" not in args.named(),
     message: "@rookery/slipshow: `lines:` was renamed `steps:`",
   )
   ```
3. Rename the test files: create `test/panic-steps-type.typ` with `#slip(steps: "yes")[x]` (same import line as the old file) and `test/panic-steps-over.typ` with the old over-test body using `steps: true`, delete the two `panic-lines-*.typ` files, and point `panics.sh` at the new names (expected substrings `"steps"` and `"both"`).
4. Add `test/panic-lines-renamed.typ`:
   ```typst
   #import "/src/lib.typ": slip
   #slip(lines: true)[a]
   ```
   and the line `expect_panic test/panic-lines-renamed.typ "renamed"` in `panics.sh`.
5. Update the demo and `check.sh` ids (`lines-step-2`, `prose-step-4`), and the readme. In the readme, rename the section heading to `` ### `steps: true` — a slip a step at a time `` and keep its content otherwise as is.

## Non-goals

- No new behaviour. Do not add selector support here.
- Do not rename `src/lines.typ`, `slip-rows`, `equation-rows`, `equation-band` or `slip-group`.
- Do not keep `lines:` as an alias. It panics (step 2).
- Do not touch any other package in this repository.

## VERIFY

Run from the flight root.

1. `cd slipshow/0.1.1 && just test` prints `units OK` (this runs `test/units.typ` and `test/panics.sh`, including the new rename panic).
2. `cd slipshow/0.1.1 && just check` passes (the demo builds and `check.sh` finds `idea:lines-step-2` and `idea:prose-step-4`).
3. `rg -n 'slip-line|LINE-KEY|line-of|lines: (true|false|")|-line-[0-9<]' slipshow/0.1.1 --glob '!node_modules/**' --glob '!dist/**'` prints nothing.
4. `rg -n -F 'slip-step' slipshow/0.1.1/src/tags.typ slipshow/0.1.1/src/slipshow.css` prints hits in both files.