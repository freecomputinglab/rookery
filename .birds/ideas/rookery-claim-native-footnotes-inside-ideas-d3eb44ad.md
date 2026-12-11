---
id: rookery-claim-native-footnotes-inside-ideas-d3eb44ad
short-id: d3
title: Claim native footnotes inside ideas
priority: 3
labels:
- feat-native-footnotes
deps:
- blocked-by:rookery-render-note-style-citations-as-core-55b82b67
closed: true
---
Touches: core/0.1.1/src/pure.typ, core/0.1.1/src/idea.typ, core/0.1.1/src/bib.typ, core/0.1.1/demo/sidenotes/content/mixed.typ, core/0.1.1/demo/sidenotes/check.sh

## Goal

Inside an `#idea`, Typst's own `#footnote[..]` should behave exactly like `@rookery/core`'s exported `footnote`: numbered per idea, a margin note under `footnotes: "horizontal"`, and an entry in the idea's Footnotes block. Authors then no longer need `#import "@rookery/core:0.1.1": idea, footnote`; importing only `idea` is enough. Today the build instead panics ("`#footnote` inside an idea is Typst's, not rookery's …"). Rookery's own `footnote` stays exported and keeps working.

## Why this works (verified at filing, typst 0.15.1 HTML)

Typst's footnote cannot be intercepted by a `show footnote` rule once it is laid out: its body still lands in the page's `<section role="doc-endnotes">` (see the comment `rg -n "Typst's own `#footnote` CANNOT be intercepted" core/0.1.1/src`, pure.typ). But core never lays out an idea's raw body directly. Every renderer rebuilds the body through `_footnoted` (bib.typ) → `_number-footnotes` (pure.typ) first. A `footnote` node REPLACED during that rebuild is never realized, so no endnote appears, even when the same raw body is also stored in a `metadata` value. Checked: a body `[A claim#footnote[The evidence.] worth *bold#footnote[inner]*.]` placed once as `metadata(body)` and once rebuilt with each `footnote` node swapped out produces no `doc-endnotes` section at all.

Inside pure.typ the name `footnote` is Typst's BUILT-IN, deliberately. The file's header comment says so (`rg -n "is TYPST'S BUILT-IN" core/0.1.1/src`, one hit). So `node.func() == footnote` there matches the native element.

## Precondition

Fly after the rookery bird "Render note-style citations as core footnotes" has landed (dependency edge added). That bird adds `_promote-cites` to bib.typ and edits `_footnoted`. This bird edits both.

## Steps

1. **Collect native footnotes.** In `core/0.1.1/src/pure.typ`, `#let _footnotes(node)` (`rg -n '^#let _footnotes' core/0.1.1/src`, one hit) returns `(node.value.rookery-fn,)` for the rookery marker. Add a case before the IK/WK check: `if node.func() == footnote { return (node.body,) }`. Do not descend into the note's own body.
2. **Number native footnotes.** In the same file, `#let _number-footnotes(node, next, mint)` (`rg -n '^#let _number-footnotes' core/0.1.1/src`, one hit) replaces the marker with `mint(next)`. Add the matching case: `if node.func() == footnote { return (node: mint(next), next: next + 1) }`. The two walkers must stay in step: the n-th collected body is the n-th minted number.
3. **Update the header comments** above `_footnotes`/`_number-footnotes`, and the FNK comment (anchor from "Why this works"), so they say both shapes are claimed: rookery's marker, and Typst's own footnote written directly in an idea body. Typst's footnote only escapes when it is produced at layout time, inside a `context` block or by a show rule, since the walk sees only raw content. Follow the repo CLAUDE.md comment style: present tense, no history.
4. **Remove the panic.** In `core/0.1.1/src/idea.typ`, find `rg -n 'if _std-footnotes\(body\).len\(\) > 0' core/0.1.1/src` (one hit). Delete that `if` block, the `panic(..)` inside it, and the comment block directly above it that explains the panic. Then run `rg -n '_std-footnotes' core/0.1.1`. If nothing else calls `_std-footnotes`, delete its definition in pure.typ and the comment above it (starting `// Typst's OWN footnotes in a body`). Also delete the header remark about it (`rg -n "_std-footnotes's" core/0.1.1/src/pure.typ`), but only if that paragraph exists solely for `_std-footnotes`. If it also covers other walkers, reword it rather than delete it.
5. **Keep `_promote-cites` out of footnotes.** In `core/0.1.1/src/bib.typ`, `_promote-cites` must not descend into a native `footnote` node. Otherwise a citation inside `#footnote[..]` would become a footnote inside a footnote. Add a stop for `node.func() == std.footnote` next to its existing metadata stop. Use `std.footnote` explicitly: bib.typ may see rookery's own `footnote` binding. Confirm the name it resolves to before relying on it.
6. **Fixture.** In `core/0.1.1/demo/sidenotes/content/mixed.typ`, add a new idea after the existing ones: `#idea("native-note", title: [Native footnote])[A paragraph using Typst's own footnote#std.footnote[Written with std.footnote, still claimed by this idea.] inside an idea.]`. `std.footnote` is used because this file imports rookery's `footnote`. It is the same element an author gets without that import. Do not add a new vertebra file: the last vertebra alphabetically settles `_citation-mode.final()` for minted pages, and a new file would change what `geom.sh` expects.
7. **Assert it.** In `core/0.1.1/demo/sidenotes/check.sh`'s python block, add a check scoped to `path.endswith("/mixed.html")`:
   - the page contains no `role="doc-endnotes"`;
   - the `native-note` card's box contains a `data-rookery="fn-ref"` immediately followed by a `data-rookery="sidenote"` span whose text contains `Written with std.footnote`.

   Reuse the script's existing `extract_div`/`extract_span` helpers. Look at how it finds a card by id (`idea:` prefixed) elsewhere in the script, and do the same.

If any anchor misses, widen to the repo root; if still missing, stop and report.

## Non-goals

- Do not stop exporting rookery's `footnote`, and do not remove it from any demo's imports.
- Do not change the `show FNK:` fallback in template.typ (`rg -n 'show FNK: it => std.footnote' core/0.1.1/src`), which handles markers outside any idea.
- Do not touch footnotes outside ideas: they stay Typst's own.
- Do not edit other packages or repositories.

## VERIFY

```
cd core/0.1.1/demo/sidenotes && just check
cd ../rheo && just check
cd ../notes && just check
rg -n 'not rookery.s' core/0.1.1/src
```

The three checks exit 0 with no `FAIL:`. The `rg` prints nothing, because the panic message is gone.