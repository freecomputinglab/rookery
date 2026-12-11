---
id: rookery-sizes-page-rows-like-the-text-around-9c643613
short-id: 9c
title: Sizes page rows like the text around them
priority: 3
labels:
- fix-page-row-size
deps: []
closed: true
---
## Problem

A page row (`[data-rookery="page-row"]`) is the row shape used for a `#window` that bottoms out to a link (`unfurl: 0`) and for the Context/Backlinks rows in a minted page's footer. It is pinned at `font-size: 1rem`. The intent, stated in the comment above the rule, is that "the row reads at body size". But `1rem` is the ROOT size, not the body text's size. On a site that scales its prose on a container rather than on `:root`, the rows come out smaller than every paragraph around them.

Measured on ohrg.org (headless Chromium, served over HTTP so its stylesheets load): `:root` is 16px, and every post paragraph and the index feed container (`div.rheo-feed-content`) are 21.33px. Yet each `unfurl: 0` window row's `<a>` is 16px, because `li.idea-page-row` computes to 16px while its parent `ul.idea-page-list` is 21.33px. Full `[data-rookery="window"]` elements set no font-size and already inherit correctly. Only the page row is pinned.

## Why `1rem` was chosen, and what replaces it

The comment gives two reasons: `[data-rookery="footer"]` sets `font-size: 0.85em`, so `1em` inside the footer would (a) render footer rows at 0.85 of body size, and (b) resolve `--idea-pad`'s `em` indent against that smaller size. Both concerns are real, and both are met by undoing the footer's scale explicitly instead of jumping to the root:

- outside the footer, a row is `1em`, which is the size of whatever prose it sits in;
- inside the footer, a row is `calc(1em / <footer scale>)`, which is exactly the size of the text the footer sits in.

To keep the two numbers from drifting, the footer's scale becomes one custom property that both rules read.

## The sites

All in `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/src/core.css`. Run each `rg` from `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1`. Each printed exactly one hit at filing, and line numbers are hints only.

1. The footer rule `[data-rookery="footer"] {` (about line 608), which contains `font-size: 0.85em;` right after a `border-top: 1px solid rgba(128, 128, 128, 0.3);` line:
   `rg -n 'border-top: 1px solid rgba\(128, 128, 128, 0.3\);' src/core.css`
2. The page-row rule `[data-rookery="page-row"] {` (about line 659), which ends with `font-size: 1rem;`:
   `rg -n '^\[data-rookery="page-row"\] \{' src/core.css`
3. The comment above it, whose bullet begins `` - `font-size: 1rem`, NOT `1em` `` (about line 653):
   `rg -n 'font-size: 1rem., NOT .1em' src/core.css`
4. For reference: other comments mention the footer's 0.85em (for example around line 795, the paragraph beginning `` `rem`, NOT `em`, because `[data-rookery="footer"]` sets ``). Those govern OTHER elements (labels, dates). Leave their rules alone, but see step 5.

## Steps

1. In the footer rule (site 1), replace `font-size: 0.85em;` with:
   ```css
   --_footer-scale: 0.85;
   font-size: calc(var(--_footer-scale) * 1em);
   ```
   `--_footer-scale` is private (leading underscore, like `--_inset` elsewhere in this sheet). Do not document it as a theme key.
2. In the page-row rule (site 2), replace `font-size: 1rem;` with `font-size: 1em;`.
3. Immediately after the page-row rule, add:
   ```css
   [data-rookery="footer"] [data-rookery="page-row"] {
     font-size: calc(1em / var(--_footer-scale, 0.85));
   }
   ```
   Check that a transcluded `#window` inside the footer, which is itself a `figure`, cannot contain a `[data-rookery="footer"]` of its own. Minted-page footers are not nested, so one division is enough. If `rg` shows a footer can nest, stop and report instead of guessing.
4. Rewrite the bullet at site 3 so it describes the present: a row inherits the size of the text it sits in (`1em`), and inside the footer it divides the footer's `--_footer-scale` back out, so it reads at body size there too. Its `em`-based indent then resolves against that body size. Say why `1rem` is not used: it is the root size, which is not the body size on a site that scales prose on a container. Per the repo's CLAUDE.md, comments describe only the present: no "used to", no issue ids.
5. Run `rg -n '0\.85' src/core.css`. If any other rule computes something from the footer's scale by repeating the literal `0.85` (as opposed to its own unrelated 0.85em sizes, such as tag pills), switch it to `var(--_footer-scale, 0.85)`. Do not change rules that merely happen to use 0.85 for their own size.
6. Add a font-size assertion to `core/0.1.1/demo/rheo/geom.sh` (it already measures pages in headless Chromium via an injected script and `--dump-dom`). Follow its existing structure. On `build/html/index.html` (it has `unfurl: 0` rows), wrap the check so the probe sets `document.documentElement.style.fontSize = "16px"` and the rows' nearest `figure` ancestor to `font-size: 20px` inline before measuring. Then assert that each `li[data-rookery="page-row"][data-rookery-window-link]` has computed `font-size` equal to its parent list's (`20px`). Also pick one minted idea page under `build/html/ideas/` that has a Backlinks or Context row (find one with `rg -l 'data-rookery="footer"' build/html/ideas | head`). Assert that a `[data-rookery="footer"] [data-rookery="page-row"]` there computes to the same font-size as the footer's parent element, within 0.01px. Print `FAIL: rowsize …` on a mismatch. Keep `geom OK` as the single success line.

## Non-goals

- Do NOT change the footer's visual size (it stays 0.85 of body).
- Do NOT set a font-size on `[data-rookery="window"]` or `[data-rookery="box"]`. They already inherit.
- Do NOT touch label/date/tag sizes (`--idea-label-size`, `--idea-tag-size`), even though some use `rem`.
- Do NOT touch `core/0.1.0/`, `.marrow.typ`, or the search package.

## Verify

Run from `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1`:

1. `just test` prints `units OK`.
2. `cd demo/rheo && just check` passes.
3. `cd demo/rheo && just geom` prints `geom OK`, including the new row-size check. As a sanity check, temporarily put `font-size: 1rem` back on the page-row rule and confirm it prints a `FAIL: rowsize` line, then restore.
4. `cd demo/pure && just build` succeeds.

Touches: core/0.1.1/src/core.css, core/0.1.1/demo/rheo/geom.sh