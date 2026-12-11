---
id: rookery-never-split-a-page-body-fetched-into-a-536c00d9
short-id: '5'
title: Never split a page-body fetched into a window
priority: 3
labels:
- fix-preview-gutter
deps:
- blocked-by:rookery-revert-idea-margin-notes-to-vertical-on-917aaaf8
closed: true
---
Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

## Goal

`@rookery/search`'s preview pane (`search/0.1.1/src/preview.js`) fetches a note's own
minted page and re-parents its body into a wrapper it builds itself. Concretely
(`search/0.1.1/src/preview.js` lines 84-97, run `rg -n 'idea-window-plain' search/0.1.1/src/preview.js`
for one hit confirming this is the file): it creates
`<div class="idea-window idea-window-plain" data-rookery="window" data-rookery-plain="plain">`
wrapping `<div class="idea-window-body" data-rookery="window-body">`, then walks every sibling of
the fetched page's head element up to (not including) its footer and appends each one — via
`inner.append(document.importNode(el, true))` — into that inner wrapper. The one sibling in that
range is always `[data-rookery="page-body"]` (`.marrow.typ` emits head, page-body and footer as
three siblings, in that order) — so the fetched page's own `[data-rookery="page-body"]` element
ends up re-parented as a DESCENDANT of a `[data-rookery="window"]`.

core.css already has a convention for "this note is embedded inside a `#window`/`#idea-body` (or,
now, a fetched preview built the same shape by hand) and must render as a plain vertical body,
never as an own split card": every rule that treats an element as an "own card" excludes one nested
inside `[data-rookery="window"] *`. But it only does this on the `[data-rookery="box"]` alternative
of its shared selector fragment, never on the `[data-rookery="page-body"]` alternative next to it:

```
[data-rookery="box"]:not([data-rookery-gutter="off"], [data-rookery="window"] *), [data-rookery="page-body"]
```

So once a page-body fragment is re-parented inside a window — exactly what the search preview
does — every rule keyed on this fragment still treats it as its own top-level card: under
`footnotes: "horizontal"`/`citations: "horizontal"` it reserves a right-gutter split
(`padding-right: calc(var(--idea-right-gutter, 0.3333) * 100%)`), shows margin notes floating into
a gutter the small preview pane has no room for, and hides its Footnotes/References block — a 2/3
+ 1/3 split inside a search preview that should render the plain vertical body a `#window` (or
`#idea-body`) always gets. This bird makes the `[data-rookery="page-body"]` alternative carry the
same window exclusion the `[data-rookery="box"]` alternative already has, everywhere that shared
fragment appears.

## Locate by anchor

`rg -n ', \[data-rookery="page-body"\])' core/0.1.1/src/core.css` — 13 hits, all in this one file,
each ending the shared "own card" selector fragment on the bare `[data-rookery="page-body"]`
alternative with no window exclusion. Ten of them are the reusable multi-line fragment (as of
filing, lines 1761, 1874, 1879, 1933, 1949, 1955, 2043, 2055, 2068, 2112):

```
:where([data-rookery="box"]:not([data-rookery-gutter="off"], [data-rookery="window"] *), [data-rookery="page-body"])
```

The other three (lines 934-936 as of filing) are the inline, non-`:where()` form the split rule
itself uses — the landmark comment starting `/* Which top-level cards split into a text column and
a right gutter` sits directly above them:

```
:root:has([data-rookery="mode"][data-rookery-footnotes="horizontal"]) :is([data-rookery="box"]:not([data-rookery="box"] *, [data-rookery="window"] *), [data-rookery="page-body"]):not([data-rookery-gutter="off"]):has([data-rookery="sidenote"]:not([data-rookery-cite])),
:root:has([data-rookery="mode"][data-rookery-citations="horizontal"]) :is([data-rookery="box"]:not([data-rookery="box"] *, [data-rookery="window"] *), [data-rookery="page-body"]):not([data-rookery-gutter="off"]):has([data-rookery="sidenote"][data-rookery-cite]),
:is([data-rookery="box"]:not([data-rookery="box"] *, [data-rookery="window"] *), [data-rookery="page-body"])[data-rookery-gutter="on"] {
```

**Do NOT touch** the head/footer split rule a little further down (landmark: the comment starting
`/* On a minted page the head (the tab and the <h1>) and the footer`, `rg -n '\[data-rookery="head"\]:has\(~ \[data-rookery="page-body"\]' core/0.1.1/src/core.css` for its two hits). That rule
addresses `[data-rookery="page-body"]`'s SIBLINGS (`~ [data-rookery="footer"]`, and `:has(~
[data-rookery="page-body"]...)` from the head side) — the search preview's wrapper never contains a
head or a footer (`preview.js` only copies the siblings BETWEEN them), so no head/footer sibling
relationship ever exists inside it, and this rule is already correctly inert there. It is out of
scope for this bird.

## Steps

1. In every one of the 13 locations the anchor above found, change the bare
   `[data-rookery="page-body"]` alternative to `[data-rookery="page-body"]:not([data-rookery="window"] *)`
   — the same exclusion the `[data-rookery="box"]` alternative right beside it already carries.
   Concretely: every occurrence of the exact substring `, [data-rookery="page-body"])` in
   `core/0.1.1/src/core.css` becomes `, [data-rookery="page-body"]:not([data-rookery="window"] *))`.
   A single project-wide find-and-replace of that exact substring is safe and covers all 13 sites —
   confirm afterward with
   `rg -c ', \[data-rookery="page-body"\]:not\(\[data-rookery="window"\] \*\)\)' core/0.1.1/src/core.css`
   (expect `13`) and `rg -c ', \[data-rookery="page-body"\])' core/0.1.1/src/core.css` (expect no
   output / zero, meaning no un-excluded occurrence is left).
2. Update the doc comment directly above the split rule (the block starting `/* Which top-level
   cards split into a text column and a right gutter`, just above line 934 as of filing) to add one
   sentence: a `[data-rookery="page-body"]` re-parented inside a `#window` — as `@rookery/search`'s
   preview pane does — is excluded from ever splitting, the same way a nested `[data-rookery="box"]`
   already is.

## Non-goals

- Do not touch the head/footer split rule's own `[data-rookery="page-body"]` references (see "Do
  NOT touch" above).
- Do not change anything in `search/0.1.1/src/preview.js` — the wrapper it builds already carries
  `data-rookery="window"` correctly; the bug is core.css failing to honour that marker for this one
  selector branch.
- Do not add a new attribute or opt-out mechanism — `[data-rookery="window"]` is already the
  correct, existing signal; this bird only makes the shared CARD selector consistent about reading
  it on both its alternatives.

## VERIFY

This reproduces the search preview's exact DOM shape as a static fixture inside
`core/0.1.1/demo/sidenotes`, extending that project's existing `geom.sh` harness — no
`@rookery/search` JS or running server needed, since the bug and its fix are pure CSS.

1. `cd core/0.1.1/demo/sidenotes && just build` — builds `build/html/rookery/core/core.css`.
2. In `core/0.1.1/demo/sidenotes/geom.sh`, locate the anchor `trap 'rm -f "$INDEX_JS" "$BLOCKS_JS"
   "$MARGIN_PAGE_JS" "$MIXED_JS"' EXIT` (`rg -n "trap 'rm -f" core/0.1.1/demo/sidenotes/geom.sh`).
   Just above that `trap` line, add:
   ```bash
   cat > "$H/_preview-fixture.html" <<'HTML'
   <!doctype html>
   <html><head><meta charset="utf-8">
   <link rel="stylesheet" href="rookery/core/core.css">
   </head><body>
   <div data-rookery="mode" data-rookery-footnotes="horizontal" data-rookery-citations="horizontal" hidden="hidden"></div>
   <div class="idea-window idea-window-plain" data-rookery="window" data-rookery-plain="plain">
     <div class="idea-window-body" data-rookery="window-body">
       <div data-rookery="page-body" style="width:400px">
         <p>Some body text.</p>
         <sup data-rookery="fn-ref"><a href="#fn-1-1">1</a></sup>
         <span data-rookery="sidenote">A margin note that must not reserve a gutter here.</span>
       </div>
     </div>
   </div>
   </body></html>
   HTML
   ```
   This reproduces `search/0.1.1/src/preview.js`'s exact wrapper shape (`idea-window
   idea-window-plain` / `data-rookery="window"` / `data-rookery-plain="plain"` around
   `idea-window-body` / `data-rookery="window-body"`) around a `[data-rookery="page-body"]` that
   carries a sidenote — the worst case for the bug this fixes, since a card WITH a sidenote is
   exactly what the split rule's `:has([data-rookery="sidenote"]...)` looks for. The mode marker
   sets BOTH `footnotes` and `citations` to `"horizontal"` so the fixture exercises every rule this
   bird touches, not just one kind.
3. Change the existing line
   `INDEX_JS="$(mktemp)"` / `BLOCKS_JS="$(mktemp)"` / `MARGIN_PAGE_JS="$(mktemp)"` /
   `MIXED_JS="$(mktemp)"` block (same file, just above the `trap` line from step 2) to add one more:
   `PREVIEW_JS="$(mktemp)"`, and add `"$PREVIEW_JS"` to the `trap 'rm -f ...' EXIT` line's quoted
   list alongside the other four.
4. Just above the line `INDEX_OUT="$(measure index "$INDEX_JS" "index.html")" ...`
   (`rg -n 'INDEX_OUT="\$\(measure' core/0.1.1/demo/sidenotes/geom.sh`), add:
   ```bash
   cat > "$PREVIEW_JS" <<'JS'
   const el = document.querySelector('[data-rookery="page-body"]');
   document.body.dataset.out = JSON.stringify({
     paddingRight: el ? getComputedStyle(el).paddingRight : null,
   });
   JS
   ```
5. Also just above that same `INDEX_OUT=` line (order between step 4's block and this one does not
   matter, both must land before `INDEX_OUT=`), add:
   ```bash
   PREVIEW_OUT="$(measure _preview-fixture "$PREVIEW_JS" "_preview-fixture.html")" || { echo "demo/sidenotes geom FAILED"; exit 1; }
   ```
6. Find the line `python3 - "$INDEX_OUT" "$BLOCKS_OUT" "$MARGIN_PAGE_OUT" "$PLAIN_WIDE_PAGE_OUT"
   "$NO_GUTTER_PAGE_OUT" "$MIXED_OUT" <<'PY'` and add `"$PREVIEW_OUT"` to the end of that argument
   list (before `<<'PY'`). Find the corresponding parsing lines just inside the heredoc (`d =
   json.loads(sys.argv[1])` through `mx = json.loads(sys.argv[6])`) and add one more line:
   `pv = json.loads(sys.argv[7])`.
7. Near the end of that same python heredoc, just before the final `if bad:` block
   (`rg -n 'if bad:' core/0.1.1/demo/sidenotes/geom.sh` — take the LAST match), add:
   ```python
   # The search preview pane (search/0.1.1/src/preview.js) re-parents a fetched
   # page's own [data-rookery="page-body"] inside a [data-rookery="window"] it
   # builds by hand — this fixture reproduces that shape directly. A page-body
   # nested in a window must never reserve a right-gutter split, however its
   # mode marker reads.
   if pv["paddingRight"] != "0px":
       bad.append(f"page-body nested in a window computes padding-right: {pv['paddingRight']}, expected 0px")
   ```
8. Run `cd core/0.1.1/demo/sidenotes && just check` — expect all of `check.sh` and `geom.sh` to
   report OK, the new assertion included (before the CSS fix in this bird's Steps section, this new
   assertion fails with `padding-right: 133.328px` — 0.3333 × 400px — confirming the fixture
   reproduces the bug; after the fix it reports `0px`).
9. `cd core/0.1.1/demo/rheo && just check` — must still pass unchanged (this bird does not touch
   anything that project's own assertions read).