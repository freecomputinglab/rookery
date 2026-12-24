---
id: rookery-paged-footnotes-block-breaks-its-line-ae6e1d7c
short-id: ae
title: Paged Footnotes block breaks its line
priority: 3
labels:
- fix-paged-footnotes-block
deps: []
closed: true
---
## Problem

In a PDF (paged target), the Footnotes block an idea appends to its body runs
inline into the body's last paragraph. A note whose last paragraph ends
"…academic publishing more generally." renders as

```
…academic publishing more generally. Footnotes
1. Knuth, The Art of Computer Programming.
```

with the bold "Footnotes" label sitting at the end of the prose line instead of
on a line of its own. This happens everywhere a body goes through `_footnoted`
on a paged target: an `#idea`'s own box, a `#window`, and `#idea-body`. HTML is
unaffected, since there the block is a `<div>` holding an `<h4>`.

The cause is the paged branch of `_fn-block-html`, which concatenates a strong
run and an enum: `[*Footnotes*] + enum(..notes)`. A `strong` is inline, and
nothing breaks the paragraph before it, so it joins the body's last paragraph.

## Where

All paths are relative to the rookery repository root. Only `core/0.1.1` is
changed. `core/0.1.0/src/state.typ` has the same line and is deliberately left
alone (see Non-goals).

1. **The bug.** Anchor (doomed text, one hit in 0.1.1; it stops matching once
   step 1 lands):

   ```
   rg -n '\[\*Footnotes\*\] \+ enum' core/0.1.1
   ```

   Printed at filing: `core/0.1.1/src/state.typ:991:    [*Footnotes*] + enum(..notes)`.
   Landmark: the `else` (paged) branch at the end of `#let _fn-block-html(notes, b)`,
   directly under the comment beginning `// Paged target: no ids and no anchors`
   (`rg -n 'Paged target: no ids and no anchors' core/0.1.1` → one hit,
   state.typ:989).

2. **The test recipe.** `core/0.1.1/Justfile`, recipe `test:`. Anchor:

   ```
   rg -n 'test/paged-cite.typ' core/0.1.1/Justfile
   ```

   One hit: the line compiling `test/paged-cite.typ` and piping `pdftotext`
   into `grep -q 'Mythical Man-Month'`. The new check goes on the line after it.

3. **The model fixture.** `core/0.1.1/test/paged-cite.typ` is the existing
   paged regression fixture checked by `pdftotext`. Copy its shape (header
   comment, `#import "/src/lib.typ": …`, `#show: rookery…`).

If an anchor misses, widen the search to the repository root. If it still
misses, report that rather than recreating the code.

## Steps

1. In `core/0.1.1/src/state.typ`, in the paged branch of `_fn-block-html`,
   replace

   ```typst
   [*Footnotes*] + enum(..notes)
   ```

   with

   ```typst
   block(strong[Footnotes]) + enum(..notes)
   ```

   `block(...)` forces a paragraph break before the label, so it starts its
   own line. Do not use `heading(...)`: a heading enters the document outline
   and picks up the consuming document's heading numbering and show rules,
   and every idea with a footnote would then add an outline entry. Leave the
   comment above the line as it is. It still describes the branch correctly.

2. Create `core/0.1.1/test/paged-footnotes.typ` with exactly this content:

   ```typst
   // Paged regression fixture for an idea's Footnotes block. Checked by
   // `just test`'s `pdftotext` step, which fails if the block's label shares a
   // line with the body's last paragraph instead of standing on its own.

   #import "/src/lib.typ": footnote, idea, rookery

   #show: rookery

   #idea(<fn-paged>)[
     The last paragraph of a note with a footnote#footnote[The footnote's own text.] ends here.
   ]
   ```

   `footnote` must be imported from the package, not left as Typst's built-in:
   rookery's shadow is what routes the footnote into the idea's own block.

3. In `core/0.1.1/Justfile`, recipe `test:`, add this line directly after the
   `test/paged-cite.typ` line and before `@echo "units OK"`, at the same
   four-space indent:

   ```
       typst compile --features html --root . test/paged-footnotes.typ /tmp/rookery-paged-footnotes.pdf && pdftotext /tmp/rookery-paged-footnotes.pdf - | grep -qx 'Footnotes'
   ```

   `grep -x` matches whole lines only, so it passes only when "Footnotes" is
   alone on its line.

## Non-goals

- Do not edit `core/0.1.0/`. It is the previous version directory and keeps
  its own copy of this code.
- Do not change the HTML/EPUB branch of `_fn-block-html`.
- Do not add a parameter (for example `footnotes: false`) to `#idea-body`,
  `#window` or `#idea` for suppressing the block. That is a separate decision.
- Do not restyle the block (size, spacing, rule) beyond what step 1 says.
- Do not try to fix the unrelated, already-failing `ligaments.typ` assertion
  described under VERIFY.

## Pre-existing failure

At filing, `just test` in `core/0.1.1` already fails on its third line,
`typst compile … demo/pure/ligaments.typ`, with
`equality assertion failed: unfiltered ideas-view must bind the aggregate ideas key exactly once`.
That failure has nothing to do with footnotes, so VERIFY runs the relevant
lines directly instead of relying on `just test` exiting 0.

## VERIFY

Run from `core/0.1.1`:

1. The new fixture puts the label on its own line (this printed `0` before
   step 1 and `1` after, on a scratch copy at filing):

   ```
   typst compile --features html --root . test/paged-footnotes.typ /tmp/rookery-paged-footnotes.pdf && pdftotext /tmp/rookery-paged-footnotes.pdf - | grep -cx 'Footnotes'
   ```

   Expect `1`.

2. The footnote body still renders:

   ```
   pdftotext /tmp/rookery-paged-footnotes.pdf - | grep -q "The footnote's own text" && echo ok
   ```

   Expect `ok`.

3. The existing paged citation check still passes:

   ```
   typst compile --features html --root . test/paged-cite.typ /tmp/rookery-paged-cite.pdf && pdftotext /tmp/rookery-paged-cite.pdf - | grep -q 'Mythical Man-Month' && echo ok
   ```

   Expect `ok`.

4. The unit tests still compile:

   ```
   typst compile --features html --root . --format pdf test/units.typ /dev/null && echo ok
   ```

   Expect `ok`.

5. `just test` now contains the new line: `rg -n 'paged-footnotes' Justfile`
   gives one hit.

## Human follow-up after landing

A consuming site resolves `@rookery` from this repository's `dev` branch by git ref
(`[packages.rookery] repo = "/home/lox/code/_tangled/fcl.ohrg.org/rookery"`, `branch = "dev"`),
so it sees the fix only once it is on `dev`. Then
compiling a paper there that has an abstract and footnotes should show the
"Footnotes" label on its own line under the abstract.

Touches: core/0.1.1/src/state.typ, core/0.1.1/test/paged-footnotes.typ, core/0.1.1/Justfile