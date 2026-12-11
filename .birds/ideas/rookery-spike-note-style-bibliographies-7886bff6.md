---
id: rookery-spike-note-style-bibliographies-7886bff6
short-id: '7'
title: Spike note-style bibliographies
priority: 2
labels:
- spike-note-style-bibliography
deps: []
closed: true
---
Touches: docs/spikes/note-style-bibliography.md, core/0.1.1/demo/notes/

## Goal

A project should be able to put its citations in footnotes by choosing a note-style bibliography, e.g. `bibliography: arguments(bytes(read("refs.bib")), style: "chicago-notes")` in `#show: rookery.with(..)`. Typst then turns each citation into a footnote, and that footnote should follow core's `footnotes:` mode (margin note under "horizontal", the Footnotes block under "vertical"). Today it does not work at all: any `@rookery/core` project with a note style fails to compile. This bird is a SPIKE. It adds a failing fixture, pins down where the fix belongs, and writes a decision record. It does not ship the fix.

## What is already known (from recon at filing, do not re-derive)

1. **Plain Typst is fine.** `typst compile --features html --format html` on a file with `@key` and `#bibliography("refs.bib", style: "chicago-notes")` emits a `<sup role="doc-noteref">` per citation and a `<section role="doc-endnotes">` holding the full note. The cite becomes an ordinary `std.footnote`.
2. **Under rheo, core fails.** Take a copy of `core/0.1.1/demo/sidenotes` and add `style: "chicago-notes"` to its `bibliography:` argument in `content/lib.typ`. `rheo compile .` then fails with `error: failed to determine link anchor` / `failed to resolve cross-link` and convergence warnings pointing at rheo's link rule (`if type(it.dest) != label { return it }`, `rheo/crates/core/src/typ/rheo.typ:65`). This happens with `footnotes:` either "horizontal" or "vertical". Without `style:` (core defaults to `chicago-author-date`, `rg -n 'insert\("style", "chicago-author-date"\)' core/0.1.1/src`, one hit in template.typ) it compiles.
3. **It reproduces with no core at all.** This single-page rheo project fails the same way (rheo.toml: `version = "0.6.2"`, `content_dir = "content"`, `formats = ["html"]`; `content/refs.bib` holds one `@article{smith2020, author = {Smith, John}, title = {A Study}, journal = {Journal of Things}, year = {2020}}`):

   ```typ
   #let _keys = state("test-keys", none)
   #_keys.update(("smith2020",))

   Some text @smith2020 continues here.

   #context {
     let k = _keys.final()
     if k != none and k.len() > 0 {
       bibliography(bytes(read("refs.bib")), style: "chicago-notes", title: [References])
     }
   }
   ```

   The same file under plain `typst compile --features html` only WARNS "document did not converge within five attempts". rheo turns that into a hard error. With a literal `#context bibliography(...)` (no state read), it compiles cleanly under rheo. So a note-style `bibliography()` whose presence or arguments depend on `state(..).final()` never converges.
4. **Core reads its bibliography config through state everywhere.** `_bib = state("rheo-idea-bib", none)` (`rg -n 'state\("rheo-idea-bib"' core/0.1.1/src`, state.typ) is read with `_bib.final()` in four places: `rg -n '_bib\.final\(\)' core/0.1.1/src` gives bib.typ `_bib-call`, bib.typ `_refs-block`, bib.typ `_sweep-block`, and state.typ `_bib-keys`. Routing only the page-level trailing sweep in `rookery()` around the state did NOT fix it, and neither did also disabling `show cite: _margin-cite`. The per-idea `_refs-block` still reads the state.
5. **Two more problems wait behind the compile error.** (a) A note-style cite's footnote is Typst's native `std.footnote`, not core's `#footnote` wrapper (which emits the `<rkfn>` marker core's footnote machinery walks, pure.typ). So it gets no margin note and does not join core's Footnotes block. It lands in Typst's own `doc-endnotes` section, outside the `data-rookery="mode"` CSS split. (b) `_margin-cite` (bib.typ) mints a `data-rookery-cite` margin span beside every cite whatever the style, duplicating the note's text. **Detection:** nothing on `cite` or `bibliography` exposes the CSL class to Typst code. The only practical detection is comparing the `style:` string the author passed (in hand in `rookery()` as `bib-args`) against a list of Typst's built-in note-style names. A custom `.csl` file cannot be classified that way.

## Steps

1. **Add the failing fixture** as a new rheo demo `core/0.1.1/demo/notes/`, copying the shape of `core/0.1.1/demo/sidenotes/` (a `rheo.toml` with `[packages.rookery] path = "../../../.."`, a `Justfile` with `build: rheo compile .`, `content/refs.bib`, and one `content/index.typ`). Its `#show: rookery.with(..)` sets `footnotes: "horizontal"` and `bibliography: arguments(bytes(read("refs.bib")), style: "chicago-notes")`, with one `#idea` citing one key and one plain `#footnote[..]`. Do NOT add it to any CI or root `just build` walk yet, and give it no `check` recipe: it is expected to fail.
2. **Separate rheo from Typst.** Using the core-free repro in fact 3, check whether rheo should tolerate this (plain Typst tolerates non-convergence with a warning). The error text itself comes from Typst's HTML link resolution, not rheo code; rheo documents its link rule's interaction with it in `/home/lox/code/_fcl/rheo/docs/link-rule.md` (`rg -l 'failed to determine link anchor' /home/lox/code/_fcl/rheo` hits only that file). Read it, and the rule at `rheo/crates/core/src/typ/rheo.typ` (`rg -n 'if type\(it.dest\) != label' /home/lox/code/_fcl/rheo/crates`), read-only. Also check whether Typst 0.15's native HTML export has the same non-convergence on the core-free repro as a paged (`--format pdf`) compile. Record which layer owns the failure.
3. **Try one core-side restructuring in a scratch copy only** (copy `core/0.1.1` outside the repo, point the fixture's `rheo.toml` `path` at it temporarily, and revert it before finishing). Emit exactly one unconditional, state-independent `bibliography(..)` per page when a note style is configured, and hide the per-idea References blocks. Record whether the fixture then compiles, and what the note-style footnotes look like in the HTML (native `doc-endnotes` or core's footnote machinery).
4. **Write `docs/spikes/note-style-bibliography.md`**, in the same register as `docs/spikes/per-note-registry.md`: the failure, which layer owns it (rheo vs core vs Typst), the options with what each costs, a recommendation, and the concrete list of core sites a fix would change (anchored as above). Cover how a note-style footnote should join core's `footnotes:` mode and how `_margin-cite` should stop duplicating it. Also say whether to detect note styles by a built-in name list and what that means for custom `.csl` files. End with a proposed breakdown into implementation birds, as a list of titles with one line each. Do not file them.

## Non-goals

- Do not change anything under `core/0.1.1/src/` in the repo. Patches live only in a scratch copy outside the repo.
- Do not edit the rheo repository.
- Do not file birds.
- Do not change `citations:` / `footnotes:` defaults (separate bird).

## VERIFY

```
test -f docs/spikes/note-style-bibliography.md && echo ok
test -f core/0.1.1/demo/notes/content/index.typ && echo ok
rg -n 'chicago-notes' core/0.1.1/demo/notes/content
rg -n 'path = "\.\./\.\./\.\./\.\."' core/0.1.1/demo/notes/rheo.toml
```

Both `test`s print `ok`, and both `rg`s hit. The fixture's `rheo.toml` must point back at the repo (`../../../..`), not at a scratch copy. `cd core/0.1.1/demo/sidenotes && just check` still passes, since nothing in `src/` changed.