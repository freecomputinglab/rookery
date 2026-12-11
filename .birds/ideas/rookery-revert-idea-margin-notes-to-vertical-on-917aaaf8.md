---
id: rookery-revert-idea-margin-notes-to-vertical-on-917aaaf8
short-id: '91'
title: Revert idea margin notes to vertical on tablet/mobile
priority: 2
labels:
- feat-mobile-vertical-margins
deps: []
closed: true
---
Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

## Goal

Under `footnotes: "horizontal"` and/or `citations: "horizontal"` (`@rookery/core`'s `rookery()`,
`core/0.1.1/src/template.typ`), an idea's own card reserves a right-gutter split and floats its
footnote/citation notes into it — see `core/0.1.1/src/core.css`'s split rule, landmark comment
`/* Which top-level cards split into a text column and a right gutter`. This split assumes a
viewport wide enough to hold a readable text column NEXT TO a readable margin column at the same
time. Below a tablet/phone width there is no room for both, so on tablet and mobile viewports every
idea must fall back to the vertical rendering (a Footnotes block, a References block, no margin
notes, no gutter) regardless of what `footnotes:`/`citations:` say — the same rendering an
unconfigured project already gets, and the same rendering a `#window`/`#idea-body` already always
gets regardless of viewport.

**Breakpoint decision, made here rather than left to the implementer:** `768px`. This file already
uses two hand-picked breakpoints for unrelated reasons — `600px` for `[data-rookery="outline"]`'s
indent (that rule's own comment, `rg -n '601px and up — tablet and desktop' core/0.1.1/src/core.css`,
explicitly scopes it to PHONE ONLY and leaves tablets untouched) and `768px` for
`[data-rookery="row"]`'s table-to-card collapse (`rg -n '@media (max-width: 768px)' core/0.1.1/src/core.css`,
first hit). This bird needs the WIDER of the two, since "tablet and mobile" must both revert
(unlike the outline rule) — so it reuses `768px` rather than introducing a third number. Below and
at 768px (`max-width: 768px`) the margin-note apparatus falls back to vertical; above it
(`min-width: 769px`) today's split behaviour is unchanged. This is a judgement call bound to one
CSS number (`769` in every `@media (min-width: 769px)` this bird adds) — if the operator wants a
different cutoff, it is a single find-and-replace across this bird's changes.

## Locate by anchor

Every rule this bird gates is already keyed on `data-rookery-footnotes="horizontal"` and/or
`data-rookery-citations="horizontal"` — `rg -n 'data-rookery-footnotes="horizontal"\|data-rookery-citations="horizontal"' core/0.1.1/src/core.css`
finds all of them (16 hits as of filing, some rules using both attributes across two selector
lines). Two of these rules share their declaration block with an UNCONDITIONAL selector
(`[data-rookery-gutter="on"]`, a per-note override independent of both mode and viewport) and must
be SPLIT rather than wrapped whole — see steps 1 and 2. The remaining ten rules stand alone and are
wrapped in full — see step 3.

**Rule A — the split/padding-right rule.** Landmark: the comment `/* Which top-level cards split
into a text column and a right gutter`, directly above these three selector lines (lines 934-936 as
of filing):
```
:root:has([data-rookery="mode"][data-rookery-footnotes="horizontal"]) :is([data-rookery="box"]:not([data-rookery="box"] *, [data-rookery="window"] *), [data-rookery="page-body"]):not([data-rookery-gutter="off"]):has([data-rookery="sidenote"]:not([data-rookery-cite])),
:root:has([data-rookery="mode"][data-rookery-citations="horizontal"]) :is([data-rookery="box"]:not([data-rookery="box"] *, [data-rookery="window"] *), [data-rookery="page-body"]):not([data-rookery-gutter="off"]):has([data-rookery="sidenote"][data-rookery-cite]),
:is([data-rookery="box"]:not([data-rookery="box"] *, [data-rookery="window"] *), [data-rookery="page-body"])[data-rookery-gutter="on"] {
  padding-right: calc(var(--idea-right-gutter, 0.3333) * 100%);
}
```
The first two selector lines are mode-conditioned (`:root:has([data-rookery="mode"]...)`); the
third (`[data-rookery-gutter="on"]`) is not — it is a per-note FORCED split
(`display-right-gutter: true`) that stays exactly as it is, at every viewport, regardless of this
bird (see Non-goals).

**Rule B — the head/footer padding rule.** Landmark: the comment `/* On a minted page the head
(the tab and the <h1>) and the footer`, directly above these six selector lines (lines 959-964 as
of filing):
```
:root:has([data-rookery="mode"][data-rookery-footnotes="horizontal"]) [data-rookery="head"]:has(~ [data-rookery="page-body"]:not([data-rookery-gutter="off"]) [data-rookery="sidenote"]:not([data-rookery-cite])),
:root:has([data-rookery="mode"][data-rookery-citations="horizontal"]) [data-rookery="head"]:has(~ [data-rookery="page-body"]:not([data-rookery-gutter="off"]) [data-rookery="sidenote"][data-rookery-cite]),
[data-rookery="head"]:has(~ [data-rookery="page-body"][data-rookery-gutter="on"]),
:root:has([data-rookery="mode"][data-rookery-footnotes="horizontal"]) [data-rookery="page-body"]:not([data-rookery-gutter="off"]):has([data-rookery="sidenote"]:not([data-rookery-cite])) ~ [data-rookery="footer"],
:root:has([data-rookery="mode"][data-rookery-citations="horizontal"]) [data-rookery="page-body"]:not([data-rookery-gutter="off"]):has([data-rookery="sidenote"][data-rookery-cite]) ~ [data-rookery="footer"],
[data-rookery="page-body"][data-rookery-gutter="on"] ~ [data-rookery="footer"] {
  padding-right: calc(var(--idea-right-gutter, 0.3333) * 100%);
}
```
Four of these six selector lines are mode-conditioned; the other two (`[data-rookery="head"]:has(~
[data-rookery="page-body"][data-rookery-gutter="on"])` and `[data-rookery="page-body"][data-rookery-gutter="on"] ~ [data-rookery="footer"]`) are the same unconditional forced-split case as Rule A's
third line, and stay as they are.

**Rules C through J — ten standalone rules, each wrapped in full.** Each is its own complete rule
(selector list plus declaration block); none shares a declaration with an unconditional selector.
Locate each by the anchor shown; the line numbers are as of filing.

- C (Footnotes-block hide, HF only) — landmark comment `/* Hidden on an own card, or a minted
  page's own body, under horizontal mode`, directly above line 1760's selector.
- D (footnote sidenote shown, HF only) — landmark comment `/* Shows a margin note on any idea's own
  card`, directly above line 1873's selector (the FIRST of the two rules under that one comment).
- E (citation sidenote shown, HC only) — the SECOND rule under that same comment, line 1878's
  selector.
- F (blockquote width forced, HF-or-HC) — landmark comment `/* Indented containers, under EITHER
  horizontal mode`, directly above line 1932's selector.
- G (`ul`/`ol` padding forced, HF-or-HC) — landmark comment `/* A list's own indent, same reasoning
  as the blockquote above`, directly above line 1948's selector.
- H (`li` indent variable, HF-or-HC) — the second rule under that same comment, line 1954's
  selector (no comment of its own; it is the sibling declaration the comment above covers too).
- I (fn-ref link deadened, HF only) — landmark comment `/* On an own card or a minted page's own
  body, a footnote marker's <a> points at a Footnotes block`, directly above line 2042's selector.
- J (doc-biblioref link deadened, HC only) — landmark comment `/* The same deadening for a
  citation's <a>, keyed on citations:`, directly above line 2054's selector.
- K (fn-ref link accent colour, HF only) — landmark comment `/* The footnote marker keeps its
  accent colour`, directly above line 2067's selector.
- L (References-block hide, HC only) — landmark comment `/* Hidden on an own card under citations:
  "horizontal"`, directly above line 2111's selector.

Confirm every one of these ten landmarks resolves to exactly one hit before editing, e.g.
`rg -n "Shows a margin note on any idea's own" core/0.1.1/src/core.css` (one hit) — if a comment's
wording has drifted since filing, widen the search to the file and locate the rule by its selector
text instead (quoted above), not by the line number.

## Steps

1. **Split Rule A.** Change it from one rule with three selectors to two rules with the same
   declaration, the mode-conditioned pair wrapped in a media query and the forced-override line
   left alone:
   ```css
   @media (min-width: 769px) {
     :root:has([data-rookery="mode"][data-rookery-footnotes="horizontal"]) :is([data-rookery="box"]:not([data-rookery="box"] *, [data-rookery="window"] *), [data-rookery="page-body"]):not([data-rookery-gutter="off"]):has([data-rookery="sidenote"]:not([data-rookery-cite])),
     :root:has([data-rookery="mode"][data-rookery-citations="horizontal"]) :is([data-rookery="box"]:not([data-rookery="box"] *, [data-rookery="window"] *), [data-rookery="page-body"]):not([data-rookery-gutter="off"]):has([data-rookery="sidenote"][data-rookery-cite]) {
       padding-right: calc(var(--idea-right-gutter, 0.3333) * 100%);
     }
   }
   :is([data-rookery="box"]:not([data-rookery="box"] *, [data-rookery="window"] *), [data-rookery="page-body"])[data-rookery-gutter="on"] {
     padding-right: calc(var(--idea-right-gutter, 0.3333) * 100%);
   }
   ```
   Add one sentence to the landmark comment above it: below `769px` (tablet portrait and phone —
   reusing the breakpoint `[data-rookery="row"]` already uses a little further down in this file)
   this split reverts to vertical, whatever `footnotes:`/`citations:` say; the unconditional
   `[data-rookery-gutter="on"]` override is a per-note request independent of viewport and keeps
   splitting at every width.

2. **Split Rule B** the same way — the four mode-conditioned selector lines go inside
   `@media (min-width: 769px) { ... }`, the two `[data-rookery-gutter="on"]`-based lines stay
   outside it, both halves keep the same declaration:
   ```css
   @media (min-width: 769px) {
     :root:has([data-rookery="mode"][data-rookery-footnotes="horizontal"]) [data-rookery="head"]:has(~ [data-rookery="page-body"]:not([data-rookery-gutter="off"]) [data-rookery="sidenote"]:not([data-rookery-cite])),
     :root:has([data-rookery="mode"][data-rookery-citations="horizontal"]) [data-rookery="head"]:has(~ [data-rookery="page-body"]:not([data-rookery-gutter="off"]) [data-rookery="sidenote"][data-rookery-cite]),
     :root:has([data-rookery="mode"][data-rookery-footnotes="horizontal"]) [data-rookery="page-body"]:not([data-rookery-gutter="off"]):has([data-rookery="sidenote"]:not([data-rookery-cite])) ~ [data-rookery="footer"],
     :root:has([data-rookery="mode"][data-rookery-citations="horizontal"]) [data-rookery="page-body"]:not([data-rookery-gutter="off"]):has([data-rookery="sidenote"][data-rookery-cite]) ~ [data-rookery="footer"] {
       padding-right: calc(var(--idea-right-gutter, 0.3333) * 100%);
     }
   }
   [data-rookery="head"]:has(~ [data-rookery="page-body"][data-rookery-gutter="on"]),
   [data-rookery="page-body"][data-rookery-gutter="on"] ~ [data-rookery="footer"] {
     padding-right: calc(var(--idea-right-gutter, 0.3333) * 100%);
   }
   ```

3. **Wrap rules C through L whole**, each in its own `@media (min-width: 769px) { ... }` block with
   nothing else changed inside it — selector list and declaration exactly as found, just indented
   one level inside the media block. Do this for all ten (C, D, E, F, G, H, I, J, K, L as located
   above). Add one clause to each rule's existing comment noting it now applies only at `769px` and
   up; for the two rules with no comment of their own (H, and Rule A/B's forced-override half,
   already covered in steps 1-2), skip this.

4. Add one new top-level comment directly above Rule A's `@media` block (before the existing
   comment there) explaining the shared mechanism once: `769px` is this file's own `768px`
   `[data-rookery="row"]` breakpoint (not `600px`'s outline breakpoint, which that rule's own
   comment scopes to phone only) — every rule gated on `data-rookery-footnotes="horizontal"` or
   `data-rookery-citations="horizontal"` in this file now additionally requires `min-width: 769px`,
   so below it every idea renders the same vertical Footnotes/References layout an unconfigured
   project gets, and the per-note `data-rookery-gutter="on"` override (Rule A/B's other half) is
   the one thing that still splits below that width, since it is an explicit request independent of
   either mode.

## Non-goals

- Do not change the `[data-rookery-gutter="on"]` behaviour at any width — a note using
  `display-right-gutter: true` keeps splitting on mobile too; that is a distinct, already-existing
  feature (an explicit per-note override, not a fallback for a mode) and is out of scope here.
- Do not touch the `600px` outline breakpoint or the `768px` `[data-rookery="row"]` breakpoint
  themselves — reuse `769px` as a NEW `min-width` condition on the rules listed above; do not modify
  either existing `@media` block.
- Do not add a CSS custom property or a Typst-side option for the breakpoint. It is a literal
  `769px` in each new `@media` rule, matching how `600px`/`768px` are already literals elsewhere in
  this file, not variables.
- Do not touch `#gutter` (`[data-rookery="gutter"]`, the sticky contents-panel-style block) — it is
  a different feature from the footnote/citation margin notes and is not mentioned in this bird.

## VERIFY

Extends `core/0.1.1/demo/sidenotes`'s existing `geom.sh`, which already measures `index.html` (has
footnote AND citation margin notes) and `mixed.html` (`citations: "vertical"` override) at a
1400×900 desktop viewport via its `measure()` bash function
(`rg -n 'measure\(\) {' core/0.1.1/demo/sidenotes/geom.sh`, one hit).

1. `cd core/0.1.1/demo/sidenotes && just build`.
2. In `geom.sh`, add one more `measure()` CALL at a narrow viewport rather than the default
   1400×900: `measure()`'s own `--window-size=1400,900` is hardcoded inside the function
   (`rg -n 'window-size=1400,900' core/0.1.1/demo/sidenotes/geom.sh`, one hit) — change `measure()`
   to take an optional fourth argument, a window size, defaulting to `1400,900` when omitted, and
   pass it through to the `chromium --window-size=...` flag. Concretely: add `local
   size="${4:-1400,900}"` near the top of the function (alongside its existing `local page="$1"
   script="$2" label="$3"`) and change `--window-size=1400,900` to `--window-size=$size`.
3. Just above the line `INDEX_OUT="$(measure index "$INDEX_JS" "index.html")" ...`, add a call at a
   375×800 (phone) width and one at 700×900 (tablet portrait, still under the 769px breakpoint) —
   both must render identically to the vertical default, since anything under 769px is in scope:
   ```bash
   INDEX_NARROW_PHONE_OUT="$(measure index "$INDEX_JS" "index.html (375px)" 375,800)" || { echo "demo/sidenotes geom FAILED"; exit 1; }
   INDEX_NARROW_TABLET_OUT="$(measure index "$INDEX_JS" "index.html (700px)" 700,900)" || { echo "demo/sidenotes geom FAILED"; exit 1; }
   ```
4. `INDEX_JS` already measures, among other things, `marginNote` (`byIdea("margin-note")`) with a
   `notes` array and a `paddingRight` — reused as-is, no changes needed to `INDEX_JS` itself.
5. Pass `"$INDEX_NARROW_PHONE_OUT"` and `"$INDEX_NARROW_TABLET_OUT"` as two more arguments to the
   existing `python3 - "$INDEX_OUT" ...` call, parse each
   (`d_phone = json.loads(sys.argv[8])`, `d_tablet = json.loads(sys.argv[9])`, adjusting the index
   to whatever position they land at after `"$MIXED_OUT"`), and assert, for EACH of the two:
   - `d["marginNote"]["paddingRight"]` is `0` (`close(d["marginNote"]["paddingRight"], 0)`) — no
     gutter reserved.
   - Every note in `d["marginNote"]["notes"]` is absent — the array itself is empty (`len(d["marginNote"]["notes"]) == 0`), since a hidden sidenote (`display: none`) contributes no box at all —
     rather than checking a display property directly, since `INDEX_JS`'s own `measure()` helper
     (inside the JS, not the bash function) does not currently report `display` for a note, only its
     geometry.
   - `d["marginNote"]["hasFootnotes"]` is `true` — the vertical Footnotes block is present (this key
     already exists in `INDEX_JS`'s `measure()`, reused as-is).
6. `cd core/0.1.1/demo/sidenotes && just check` — expect all of `check.sh` and `geom.sh` to report
   OK, the four new width-scoped assertions included. Before this bird's CSS changes, the two new
   `NARROW` measurements report a non-zero `paddingRight` and a non-empty `notes` array (the current,
   pre-fix behaviour, splitting at every width); after this bird's changes they report zero
   padding and no notes at all widths at or below 768px.
7. `cd core/0.1.1/demo/rheo && just check` — must still pass unchanged (that project's own fixture
   sets no `footnotes:`/`citations:` and stays on the vertical default at every width already, so
   nothing there exercises the new media queries).