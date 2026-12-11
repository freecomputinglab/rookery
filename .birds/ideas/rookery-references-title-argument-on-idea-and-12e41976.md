---
id: rookery-references-title-argument-on-idea-and-12e41976
short-id: '12'
title: references-title argument on idea and idea-body
priority: 3
labels:
- feat-references-title
deps: []
closed: true
---
## Problem

The heading over an idea's References block is hard-coded as `[References]`.
A document that wants a different title, for example "Bibliography" in a
conference submission or "Works Cited", has no way to set it, short of a show
rule that rewrites every bibliography heading after the fact.

This bird adds a `references-title:` argument to `#idea` and `#idea-body`,
defaulting to `[References]`, so existing output is unchanged.

## How the title reaches the page

Every References block is drawn by `_refs-block` in `core/0.1.1/src/bib.typ`.
It calls `_bib-call([References])` in both its html/epub branch and its paged
branch. `_bib-call(title)` passes `title` to Typst's `bibliography(title: …)`.
So the change is to give `_refs-block` a `title:` parameter, then pass a new
argument through from the three call sites that belong to `#idea` and
`#idea-body`.

All paths below are relative to the rookery repository root. Only
`core/0.1.1` changes.

## Where

1. **`_refs-block`'s signature.** Anchor (one hit at filing, `core/0.1.1/src/bib.typ:130`):

   ```
   rg -n '^#let _refs-block\(keys, card: none, id: none, attrs: \(:\)\)' core/0.1.1
   ```

2. **The two hard-coded titles inside `_refs-block`.** Anchor (two hits at
   filing, `bib.typ:139` and `bib.typ:141`, both inside `_refs-block`, the
   html branch and the `} else {` paged branch):

   ```
   rg -n '_bib-call\(\[References\]\)' core/0.1.1/src/bib.typ
   ```

   `core/0.1.1/src/template.typ` also contains `_bib-call([References])`
   (around lines 963 and 965, the page-level references). Those are NOT part
   of this bird; leave them alone.

3. **`#idea-body`'s signature.** Anchor (one hit, `core/0.1.1/src/window.typ:605`):

   ```
   rg -n '^#let idea-body\(name, unfurl: 1, limit: none\)' core/0.1.1
   ```

4. **`#idea-body`'s References call.** Anchor (one hit, `window.typ:627`,
   inside `idea-body`):

   ```
   rg -n 'let inner = _footnoted\(shown\) \+ _refs-block' core/0.1.1
   ```

5. **`#idea`'s signature.** `core/0.1.1/src/idea.typ:72`, the long one-line
   `#let idea(level: 1, title: none, …` signature. Anchor on its tail (one hit):

   ```
   rg -n 'display-bibliography: auto, \.\.args\) = \{' core/0.1.1/src
   ```

6. **`#idea`'s two References calls**, both inside `#idea`'s body (one in the
   html/epub card branch, one in the paged `} else {` branch commented
   "`align(start)`, and it is load-bearing"):

   ```
   rg -n '_refs-block\(_own-cited-keys\(body\)' core/0.1.1/src/idea.typ
   ```

   Two hits at filing: `idea.typ:660`
   (`_refs-block(_own-cited-keys(body), card: (bib: bib, gutter: gutter))`)
   and `idea.typ:685` (`}) + _refs-block(_own-cited-keys(body)), IK)`).

7. **The test recipe.** `core/0.1.1/Justfile`, recipe `test:`. Anchor:

   ```
   rg -n 'test/paged-footnotes.typ' core/0.1.1/Justfile
   ```

   One hit. The new check goes on the line after it, before `@echo "units OK"`.

If an anchor misses, widen the search to the repository root. If it still
misses, report that instead of guessing.

## Steps

1. In `bib.typ`, change `_refs-block`'s signature to

   ```typst
   #let _refs-block(keys, card: none, id: none, attrs: (:), title: [References]) = {
   ```

   and replace BOTH `_bib-call([References])` inside `_refs-block` with
   `_bib-call(title)`. Add one line to the comment block directly above
   `_refs-block`: `` `title:` is the block's heading. ``

2. In `window.typ`, change `#idea-body`'s signature to

   ```typst
   #let idea-body(name, unfurl: 1, limit: none, references-title: [References]) = context {
   ```

   and in its `let inner = …` line, change
   `_refs-block(_own-cited-keys(shown, windows-claim: unfurl > 1))` to
   `_refs-block(_own-cited-keys(shown, windows-claim: unfurl > 1), title: references-title)`.
   In the comment block above `#let idea-body(`, add one sentence:
   `` `references-title` is the heading over the body's References block. ``

3. In `idea.typ`, in `#idea`'s signature, insert
   `references-title: [References], ` directly before `..args`, so the tail
   reads `display-bibliography: auto, references-title: [References], ..args) = {`.
   It must come before `..args`, or it is swallowed as an ordinary argument.

4. In `idea.typ`, add `title: references-title` as the last argument of both
   `_refs-block(...)` calls from site 6:

   - `_refs-block(_own-cited-keys(body), card: (bib: bib, gutter: gutter), title: references-title)`
   - `}) + _refs-block(_own-cited-keys(body), title: references-title), IK)`

5. Create `core/0.1.1/test/paged-references-title.typ` with exactly:

   ```typst
   // Paged regression fixture for `references-title:` on `#idea` and
   // `#idea-body`. Checked by `just test`'s `pdftotext` step, which fails if
   // either custom title is missing from the compiled PDF.

   #import "/src/lib.typ": idea, idea-body, rookery

   #show: rookery.with(
     bibliography: arguments(
       bytes(
         "@book{brooks1975, author = {Brooks, Frederick P.}, title = {The Mythical Man-Month}, publisher = {Addison-Wesley}, year = {1975}}",
       ),
       style: "chicago-author-date",
     ),
   )

   #idea(<refs-titled>, references-title: [Works Cited])[
     A note citing @brooks1975.
   ]

   #idea-body(<refs-titled>, references-title: [Bibliography])
   ```

6. In `core/0.1.1/Justfile`, recipe `test:`, add this line directly after the
   `test/paged-footnotes.typ` line, at the same four-space indent:

   ```
       typst compile --features html --root . test/paged-references-title.typ /tmp/rookery-paged-references-title.pdf && pdftotext /tmp/rookery-paged-references-title.pdf - | grep -qx 'Works Cited' && pdftotext /tmp/rookery-paged-references-title.pdf - | grep -qx 'Bibliography'
   ```

## Non-goals

- Do not change `#window`, its combined References block (`window.typ`, the
  `_refs-block(bib-keys.dedup(), …)` call), or any `_refs-block` call in
  `transclusion.typ`. A transcluded or windowed copy of an idea keeps saying
  "References". Whether `#idea`'s setting should travel with its transclusions
  is a separate decision.
- Do not touch the page-level `_bib-call([References])` calls in `template.typ`.
- Do not add a project-wide default (a `rookery.with(references-title: …)`
  option).
- Do not edit `core/0.1.0/`.
- Do not fix the unrelated, already-failing `demo/pure/ligaments.typ` assertion
  (see VERIFY).

## Pre-existing failure

At filing, `just test` in `core/0.1.1` already fails at
`demo/pure/ligaments.typ` with
`equality assertion failed: unfiltered ideas-view must bind the aggregate ideas key exactly once`.
That is unrelated, so VERIFY runs the relevant lines one by one.

## VERIFY

Run from `core/0.1.1`. Steps 1 to 5 were all checked against a scratch copy
with these exact edits at filing.

1. Both custom titles render, each on its own line:

   ```
   typst compile --features html --root . test/paged-references-title.typ /tmp/rookery-paged-references-title.pdf && pdftotext /tmp/rookery-paged-references-title.pdf - | grep -xE 'Works Cited|Bibliography'
   ```

   Expect exactly two lines: `Works Cited`, then `Bibliography`.

2. The default is unchanged: the existing paged citation fixture still says
   "References" where it did before, and still finds its citation:

   ```
   typst compile --features html --root . test/paged-cite.typ /tmp/rookery-paged-cite.pdf && pdftotext /tmp/rookery-paged-cite.pdf - | grep -q 'Mythical Man-Month' && echo ok
   ```

   Expect `ok`.

3. The paged footnotes fixture still passes:

   ```
   typst compile --features html --root . test/paged-footnotes.typ /tmp/rookery-paged-footnotes.pdf && pdftotext /tmp/rookery-paged-footnotes.pdf - | grep -cx 'Footnotes'
   ```

   Expect `1`.

4. The unit tests compile:

   ```
   typst compile --features html --root . --format pdf test/units.typ /dev/null && echo ok
   ```

   Expect `ok`.

5. `rg -n 'paged-references-title' Justfile` gives one hit.

## Human follow-up after landing

waterline resolves `@rookery` from this repository's `dev` branch by git ref,
so it sees the argument only once `dev` is moved to include it and pushed.
Then waterline's `rookery/nest/papers/2027-naples-mediatheory/submission.typ`
can drop its `show std.bibliography` rename and pass
`references-title: [Bibliography]` to `#idea-body(<naples-mediatheory-abstract>)`
instead.

Touches: core/0.1.1/src/bib.typ, core/0.1.1/src/window.typ, core/0.1.1/src/idea.typ, core/0.1.1/test/paged-references-title.typ, core/0.1.1/Justfile