---
id: rookery-lets-a-label-inside-an-idea-body-241e7dc1
short-id: '241'
title: Lets a label inside an idea body survive its minted page
priority: 3
labels:
- fix-idea-body-labels
deps: []
closed: true
---
A Typst label placed inside an `#idea` body, and referenced anywhere, fails the whole compile with `label <eg> occurs multiple times in the document`. This bird adds a public helper, `labelled(name, it)`, to `@rookery/core` 0.1.1. It attaches a real label to `it` only where the body is written, its canonical placement. Every copy of the body (the minted `ideas/<id>.html` page, a `#window` transclusion) renders `it` without a label. So `@name` resolves everywhere to the one canonical element.

All paths below are relative to this repository's root (`/home/lox/code/_tangled/fcl.ohrg.org/rookery`).

## Why it happens

`#idea` renders its body once at the call site, straight from the raw `body` argument. The HTML card branch in `core/0.1.1/src/idea.typ` does this with `header + _footnoted(body)`, and that path never goes through `_flatten`. The same body is placed AGAIN, in the same compile, by `_flatten`. That happens in three places: at registration, where `body: _flatten(body),` in the `rec` record of `idea.typ` caches it; on the minted page, where `.marrow.typ`'s mint loop does `let flat = _body-at(rec, depth: minted-depth)`; and in a `#window` expansion inside `_flatten` itself. A label inside the body is therefore declared twice, and a reference to it is ambiguous. Without a reference, Typst tolerates the duplicate. Minimal repro:

```
#import "@rookery/core:0.1.1": idea
#idea("labeled-note", title: [Labeled note])[
  #figure([Example body content.]) <eg>
  See @eg for details.
]
```

Facts established by testing before filing, so you need not re-derive them:
- A `show` rule CANNOT strip a label. Typst reattaches the element's label to whatever the rule returns.
- A dynamic `#label(name)` built from a string attaches a working, referenceable label to the element before it.
- The "am I a copy" signal must be a COUNTER in a `state`, not a boolean, because copies nest (a window inside a minted page). `context` re-reads it at each placement.
- `_flatten` is the single choke point every copy goes through, and the canonical placement never goes through it. So bracketing `_flatten`'s return value covers every copy at once.

## Where

- `core/0.1.1/src/state.typ`: `rg -nF '#let _window-depth = state(' core` has one hit (line 90 at filing). The new state goes on the line after it.
- `core/0.1.1/src/transclusion.typ`, function `_flatten`: `rg -nF '#let _flatten(body, depth: 1) = {' core` has one hit (line 358 at filing). Its LAST line is a bare `  body`, followed by `}` and then the comment found by `rg -nF "// A note's body at a given nested-window budget" core`, which has one hit (line 535 at filing, so the bare `body` is at line 532). That final bare `body` is the one to change. `_flatten` contains other lines mentioning `body`, so locate it as "the last expression before the closing brace that precedes that comment".
- The export: `core/0.1.1/src/lib.typ` already does `#import "transclusion.typ": *`, so a new top-level `#let labelled` in `transclusion.typ` becomes public with no further edit. Check this with `rg -nF 'import "transclusion.typ"' core/0.1.1/src/lib.typ`.
- The end-to-end test harness: `core/0.1.1/demo/rheo/`. It has `content/` (the demo pages), `check.sh` (numbered grep assertions on `build/html`, using a `note` helper), and a `Justfile` whose `check` recipe builds and then runs `./check.sh`.

## Steps

1. In `core/0.1.1/src/state.typ`, directly after the `_window-depth` line, add:
   ```
   #let _copy-depth = state("rheo-copy-depth", 0)
   ```
   Give it a one-line comment in the file's own style: how many `_flatten` copies deep the current position is, where 0 means the canonical placement. Make sure `transclusion.typ` can see it. Check how it already imports `_window-depth` (`rg -n '_window-depth' core/0.1.1/src/transclusion.typ`) and import `_copy-depth` the same way.
2. In `_flatten`, change that final bare `body` to:
   ```
   _copy-depth.update(d => d + 1) + body + _copy-depth.update(d => d - 1)
   ```
3. In `core/0.1.1/src/transclusion.typ`, add after `_flatten` a public function with a short header comment. The comment should say it is the way to put a referenceable label inside an idea body, why a plain `<label>` breaks there, and that the name is global, so a long body should prefix its names (e.g. with the idea's id):
   ```
   #let labelled(name, it) = context {
     if _copy-depth.get() > 0 { it } else { [#it #label(name)] }
   }
   ```
4. Add a demo page `core/0.1.1/demo/rheo/content/labelled.typ`, modelled on an existing page in that directory, with the `#import` form its neighbours use. It needs: an `#idea("labelled-note", ...)` whose body has `#labelled("lbl-eg", figure([Example body.], caption: [an example]))` and then `See @lbl-eg.`; a `#window(<labelled-note>)` of that idea on the same page; and outside any idea, `#labelled("lbl-plain", figure([Plain.], caption: [plain]))` followed by `See @lbl-plain.`. If the demo's `rheo.toml` lists its spine explicitly and not by glob, add the page there too.
5. Add a numbered assertion block to `check.sh` in its existing style. It must check that the demo's `labelled.html` contains `id="lbl-eg"` exactly once, that `ideas/labelled-note.html` exists and contains no `id="lbl-eg"`, that it does contain `href="../labelled.html#lbl-eg"` (adjust the relative path to where the page actually builds, and say so in your report), and that `labelled.html` contains `id="lbl-plain"`.
6. Run `cd core/0.1.1/demo/rheo && just check`, then `cd core/0.1.1/demo/rheo && just check-typst`, and fix what fails, inside the files named in Touches only.

## Do NOT

- Do NOT cut a new version directory (`core/0.1.2/`). Edit 0.1.1 in place. Consumers import `@rookery/core:0.1.1` and fetch this repo's `dev` branch by git, so a new version would be invisible to them.
- Do NOT try to namespace `name` automatically inside `labelled`. A call can sit arbitrarily deep in arguments, so it has no reliable way to know which idea it is in. Prefixing is the caller's job, and the comment says so.
- Do NOT change how footnotes or citations are placed (`_footnoted`, `bib.typ`). They use a different, re-rendering mechanism on purpose.
- Do NOT try to make figure NUMBERS agree between the canonical page and its copies. A copy's figure takes the next number in the shared counter ("Figure 2" on the minted page for what the canonical page calls "Figure 1"). That is existing behaviour of the one-compile bundle and out of scope. Mention it in the helper's comment if you like.
- Do NOT edit anything outside `core/0.1.1/`, and do not touch the waterline repository.

Touches: core/0.1.1/src/state.typ, core/0.1.1/src/transclusion.typ, core/0.1.1/demo/rheo/content/labelled.typ, core/0.1.1/demo/rheo/check.sh, core/0.1.1/demo/rheo/rheo.toml

## After landing (for the human, not the worker)

Waterline (`/home/lox/code/waterline`) consumes this package through `[packages.rookery] repo = "/home/lox/code/_tangled/fcl.ohrg.org/rookery"`, `branch = "dev"` in its `rookery/rheo.toml`. rheo resolves that by git commit, not from the working tree. The change reaches waterline only once it is committed on `dev` here. Waterline has a parked bird waiting on that, "Restores the take-home's figure cross-references", which uses `labelled` in `rookery/grad/jobs/25-26/typst-summer/take-home.typ`.

## VERIFY

1. `cd core/0.1.1/demo/rheo && just check` exits 0. This covers the build (the repro shape no longer errors) and every `check.sh` assertion, the new ones included.
2. `cd core/0.1.1/demo/rheo && just check-typst` exits 0, so the native no-rheo path still compiles with the new state.
3. `grep -c 'id="lbl-eg"' core/0.1.1/demo/rheo/build/html/ideas/labelled-note.html` prints `0`.
4. `rg -n '#let labelled' core/0.1.1/src/transclusion.typ` prints one hit.