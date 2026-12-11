---
id: rookery-scroll-code-blocks-inside-notes-a1b1a68c
short-id: a1
title: Scroll code blocks inside notes
priority: 2
labels:
- fix-core-pre-overflow
deps: []
closed: true
---
**Code blocks inside a rookery note scroll on their own instead of widening the page.**

A Typst code block compiles under rheo to `<pre><code data-lang="…">…</code></pre>`. Inside an idea box (`[data-rookery="box"]`) or a window (`[data-rookery="window"]`), `core.css` has no rule for `pre` at all, so a long code line stretches the box and the whole page scrolls sideways. This shows up badly in bower's generated books, which are mostly code. Rheo's own default stylesheet (`rheo/crates/html/src/templates/style.css`) has no `pre` rule either, and it is suppressed anyway whenever a package such as rookery ships CSS, so in practice rookery is the only stylesheet a rookery page gets. That makes the fix rookery's.

Touches: core/0.1.1/src/core.css, core/0.1.1/demo/rheo/content/index.typ, core/0.1.1/demo/rheo/geom.sh

All paths below are relative to the flight root. `core/0.1.1` is NOT released (the only release tag is `core-0.1.0`), so edit `core/0.1.1/` in place; do not run `just bump`.

**Locations (anchors run at filing; each printed one hit).**
- The shared box/window rule in `core/0.1.1/src/core.css`, the block starting `[data-rookery="box"],` / `[data-rookery="window"] {` that sets the left rule's `background-image` and `padding-left`. Anchor: `rg -n 'padding-left: calc\(var\(--idea-pad, 0.5em\) \+ var\(--idea-rule-width, 2px\)\);' core/0.1.1/src` → `core.css:972`.
- The demo note to put a fixture beside: `rg -n '^#idea\("root-note"' core/0.1.1/demo` → `core/0.1.1/demo/rheo/content/index.typ:16`.
- The geometry harness, second check's header comment: `rg -n 'header row does not jump when a window is toggled' core/0.1.1/demo` → `core/0.1.1/demo/rheo/geom.sh:80`. The script ends with `echo "geom OK"`.
If an anchor prints nothing, widen the search to the flight root; if still nothing, report the miss rather than guess.

**Decisions already made — do not re-derive.**
- Scroll the `pre`, never the box. Add `overflow-x: auto` and `max-width: 100%` on `pre` inside `[data-rookery="box"]` and `[data-rookery="window"]`. Do NOT put `overflow`, `contain`, `display: flow-root`, flex or grid on `[data-rookery="box"]`, `[data-rookery="window"]` or their enclosing `figure`: another bird (rookery-right-gutter-split-for-margin-notes-ee56ebd5) relies on the box NOT being a block formatting context, because margin notes float out of it.
- Leave inline `code` (outside `pre`) alone, and do not set fonts, colours or sizes. `core.css` is deliberately thin ("only the affordances", per its header), and this is an affordance.
- If the measurement in step 3 still shows page overflow after the `pre` rule because some grid or flex ancestor grows to fit the `pre` (an item's default `min-width: auto`), the fix is `min-width: 0` on that ancestor, and only that. Say which ancestor in the bank message's body.
- House style: put a block comment directly above the new rule, starting with an ALL-CAPS lead phrase and giving the reason, as the surrounding rules do. Place the rule straight after the shared box/window rule above. Comments describe the code as it is now, with no history.

**Steps.**
1. In `core/0.1.1/src/core.css`, add after the shared box/window rule:
   ```css
   [data-rookery="box"] pre,
   [data-rookery="window"] pre {
     overflow-x: auto;
     max-width: 100%;
   }
   ```
   with its comment as described above.
2. In `core/0.1.1/demo/rheo/content/index.typ`, add a new note after the `root-note` idea's closing `]`. Call it `#idea("wide-code", title: [Wide code])[ … ]`. Its body is one sentence saying it pins code-block overflow, then a fenced code block (```` ```rust ````) holding one line of at least 300 characters, for example a `let` binding of a long string literal. Use `idea` as already imported in that file from `lib.typ`, not the package's own.
3. In `core/0.1.1/demo/rheo/geom.sh`, add a check before the final `if [ "$fail" -ne 0 ]` / `echo "geom OK"`, written in the same shape as the existing checks: inject a probe script into a copy of `build/html/index.html`, then run `chromium --headless=new … --dump-dom` and read a `data-out` attribute. The probe records `document.documentElement.scrollWidth`, `document.documentElement.clientWidth`, and whether any `pre` exists inside a `[data-rookery="box"]`. Run it at `--window-size=1400,900` and at `--window-size=400,900`, both at DPR 1. FAIL if no `pre` was found in a box, or if `scrollWidth > clientWidth` at either size. Give the check a header comment like the others.
4. Before step 1's CSS is in place, `just geom` should FAIL on the new check. Confirm it does: build once with the rule temporarily commented out. That proves the check measures the bug. Then restore the rule.

**Do NOT** edit any other package (`search/`, `slipshow/`, …), edit `core/0.1.0/`, bump versions, add a `test/browser` suite, or change any rule other than the one added (apart from the single `min-width: 0` fallback allowed above).

**VERIFY** (run in `core/0.1.1/demo/rheo`; rheo and chromium are on PATH on this machine):
- `just geom` prints `geom OK`. Every existing check still passes, along with the new overflow check at both widths.
- `just check` passes. If one of its existing assertions fails only because the new `wide-code` note adds a page or a note, update that assertion to include it and say so in your report. Change nothing else in `check.sh`.
- In `core/0.1.1`, `just test` passes.
- Report whether step 4's deliberate failure was observed.

**After landing (human, not the worker):** bower compiles its books against `--rookery-path /home/lox/code/_tangled/fcl.ohrg.org/rookery`, which reads this checkout's working tree directly. So the fix reaches bower's `watch` as soon as it lands in the nest. Consumers that fetch rookery by git ref need the `dev` bookmark moved onto the landing commit.