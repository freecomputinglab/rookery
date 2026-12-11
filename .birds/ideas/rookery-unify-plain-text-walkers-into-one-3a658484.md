---
id: rookery-unify-plain-text-walkers-into-one-3a658484
short-id: 3a
title: Unify plain-text walkers into one
priority: 2
labels:
- fix-plain-text-walker
deps:
- blocked-by:rookery-split-ideate-and-limit-across-styled-238c005e
closed: true
closed-at: 2026-11-22T10:25:23+01:00
---
## Goal

ONE content-to-string walker in core, used for titles, ids, derived titles, `<title>`, index rows and the search index, that gives the words a reader sees. Typst 0.15.1 has no built-in for this (`content.plain-text()` does not exist, and `str(content)` errors), so a walker is unavoidable. But core has TWO that have drifted apart: `_plain-with` (titles) and `_body-text-with` (bodies) in `src/pure.typ`. Only the body one unwraps `styled`, so a word the reader sees vanishes from every title.

## Measured defects (typst 0.15.1)

| input | reader sees | today |
|---|---|---|
| title `On #text(style: "italic")[Being] and Time` | On Being and Time | `_plain` → `"On  and Time"` (also the id slug) |
| title after `#set text(lang: "fr")`, `#upper[hello] world` | the text | `""`, `" world"` |
| `Title#footnote[source]` | Title¹ | `"Titlesource"` |
| `#hide[secret]` | nothing | `"secret"` appears |
| `$x_1$`, `$f'(x)$`, `$frac(a,b)$`, `$sqrt(x)$`, `$hat(x)$`, `$binom(n,k)$`, `$mat(1,2;3,4)$` | the math | dropped entirely, base included (`f'(x)` → `(x)`) |
| `$vec(1,2)$`, table/grid cells, `#block[one]#block[two]`, `one#h(1em)two` | separate words | glued: `12`, `xyzw`, `onetwo` |
| terms list `/ Term: desc`, `#figure(image(..), caption: [Cap])`, `quote(attribution: [Who])` | term/desc, caption, attribution | dropped |
| `_plain([])` | — | `none`, not a str. `validate.typ` then calls `.trim()` on it |
| `_plain` generally | — | no whitespace collapse/trim (doubled spaces, raw `\n`, nbsp kept) |

## Design (decided)

1. **One walker**, `_text-with(c, resolve)`, replacing both. `_plain-with(c, resolve)` becomes `_text-with(c, resolve)` collapsed (`.replace(regex("\s+"), " ").trim()`), and `_body-text-with` is deleted, with `_body-plain-with` calling `_text-with` the same way. Keep the public private-API names `_plain`, `_plain-with`, `_body-text`, `_body-plain`, `_body-plain-with` as thin aliases, because callers and units use them. ALWAYS returns a str (use `_join`, which already exists in pure.typ, for every array join).
2. Branch order in `_text-with`:
   - `none` → `""`. `str` → itself. Any non-content value → `""`.
   - unwrap `styled` (`while repr(c.func()) == "styled" { c = c.child }`);
   - `ref` → `resolve(c)`. `metadata` → `""`. **`footnote` → `""`. `hide` → `""`** (not visible);
   - `smartquote` → the existing ASCII branch (keep its comment);
   - space → `" "`. `parbreak`, `linebreak`, `colbreak`, `h` → `" "`;
   - `.has("text")` → str as is, content recursed (keep the existing guard);
   - math: `attach` → base, then `b`, then `t` (and `tl`, `bl`, `tr`, `br` when present), joined with NO separator (`x1`, `f′(x)`, matching how `#sub`/`#super` already read). `primes` → `"′" * count`. `frac` → num `+ "/" +` denom. `root` → `"√"` + radicand, with the index (if any) in front. `binom` → upper `+ " " +` lower. `accent` → base. `mat` → every cell, space-joined;
   - `terms.item` → term `+ ": " +` description. `figure` → body + `" "` + caption (when present). `quote` → body + (attribution → `" — "` + attribution);
   - **separator containers**: `table`, `grid`, `stack`, `math.vec`, `math.cases`, `list`, `enum`, `terms` → children space-joined. `block` and `item` → `" " + inner + " "` (item already does this in the body walker);
   - `.has("children")` → `_join` of children. `.has("body")` → body;
   - else `""`.
3. `_upper`/`_lower` cases are opaque styles, so they are NOT applied (non-goal), but the text must be present.

## Ids may change. Read before starting.

Ids are public. `idea.typ` derives an untitled-or-titled note's slug from `_plain(title)` (`rg -n 'let slug = if not named and title != none' core/0.1.1/src`). Any title that today loses a styled word, math or footnote will get a DIFFERENT id after this change. That is the bug being fixed, but it moves permalinks. Do NOT add a compatibility shim. List in your report which of the unit fixtures' ids changed, and leave the waterline check to the human (below).

## Locate by anchor

Relative to `core/0.1.1/` in the flight. Search from the flight root if an anchor misses. If it still misses, report and stop.

- `rg -n '#let _plain-with\(c, resolve\)' core` → `src/pure.typ`. `#let _plain(c)` is below it.
- `rg -n '#let _body-text-with\(c, resolve\)' core` → `src/pure.typ`. `_body-text`, `_body-plain-with`, `_body-plain`, `_derived-title-with` follow it.
- `rg -n '^#let _join\(arr\)' core` → `src/pure.typ`.
- `rg -n 'let t = _plain\(v.title\)' core` → `src/validate.typ` (relies on a str; fine once design 1 holds).
- Existing unit sections: `rg -n -- '---- _body-text / _body-plain' core/0.1.1/test` and the `_plain` asserts (`rg -n 'assert.eq\(_plain\(' core/0.1.1/test/units.typ`). Existing expectations that encode the OLD whitespace (doubled spaces) or dropped words must be updated to the new correct value. Anything else failing is a regression in your walker.

## Steps

1. Write `_text-with` per design 2. Rewire the aliases per design 1. Delete `_body-text-with`.
2. Update the banner comments above the walker to describe the single walker as it now stands. The project's comment style describes current code, not history.
3. Add a unit section covering every row of the defects table (expected values as in design 2), plus `_plain([]) == ""`.
4. Run the unit fixture and fix expectations per the last Locate bullet.

## Non-goals

- Do not apply `upper`/`lower` case or `#show` text replacements (impossible in a pure walk).
- Do not change `_derived-title-with`'s truncation logic, `_id-slug`, or the search package.
- Do not touch footnote/citation/ideate code, `core/0.1.0/`, or `demo/pure/ligaments.typ` (already failing on `dev`).

## VERIFY

From `core/0.1.1/` in the flight:

1. `typst compile --features html --root . --format pdf test/units.typ /dev/null` exits 0.
2. `typst compile --features html --root . --format pdf --input rookery-exclude=c --input rookery-include=a test/inputs.typ /dev/null` exits 0.
3. `rg -n '#let _body-text-with' src` prints nothing, and `rg -n '#let _text-with' src/pure.typ` prints one line.
4. The other fixtures still compile: `test/positional.typ`, `test/footnotes.typ` and `test/styled.typ` (from earlier birds), each with `--format html` to `/dev/null`.

## Human follow-up after landing

Before moving rookery's `dev` bookmark, build waterline (`just build` in `/home/lox/code/waterline`) against the old and the new rookery, and diff the list of `rookery/build/html/ideas/*.html` filenames. Any id that moved is an old permalink, so add a redirect or pin the idea's name.

Touches: core/0.1.1/src/pure.typ, core/0.1.1/src/validate.typ, core/0.1.1/test/units.typ