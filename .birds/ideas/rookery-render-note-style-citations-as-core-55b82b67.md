---
id: rookery-render-note-style-citations-as-core-55b82b67
short-id: '55'
title: Render note-style citations as core footnotes
priority: 4
labels:
- feat-note-style-citations
deps: []
closed: true
---
Touches: core/0.1.1/src/template.typ, core/0.1.1/src/bib.typ, core/0.1.1/demo/notes/rheo.toml, core/0.1.1/demo/notes/content/index.typ, core/0.1.1/demo/notes/Justfile, core/0.1.1/demo/notes/check.sh, .github/workflows/check.yml, docs/spikes/note-style-bibliography.md

## Goal

With a note-style bibliography (`bibliography: arguments(.., style: "chicago-notes")` in `#show: rookery.with(..)`), every prose citation should become one of `@rookery/core`'s OWN footnotes. It then follows `footnotes:` like any hand-written `#footnote`: a margin note beside the text under `footnotes: "horizontal"`, an entry in the card's Footnotes block under "vertical". Today two things go wrong. The build fails in HTML export (`error: failed to determine link anchor`). And where it does compile (a literal bibliography outside core), the citation lands as a Typst-native endnote at the bottom of the page, which core never sees.

## Facts established before filing (typst 0.15.1, HTML export; do not re-derive)

- Under a note-class CSL, only a citation in the default `"normal"` form (a bare `@key`, `@key[p. 9]`, or `#cite(<key>)`) makes Typst mint a native footnote. The forms `"prose"`, `"author"`, `"year"` and `"full"` mint none. A bare `@key` is a `ref` node in the raw markup, and Typst later turns it into a `cite` with `form: "normal"`.
- The build failure is the link anchor of that native footnote never converging. Once no normal-form citation is left, core's existing state-driven bibliography plumbing (`_bib-call`, `_refs-block`, `_sweep-block`, `.marrow.typ`) compiles cleanly under a note style. Do not restructure those.
- A normal-form citation written inside a `#footnote[..]` mints a second, NESTED native footnote under a note style.
- `cite(label(k), supplement: s, form: "full")` renders the bibliography-entry form plus the supplement ("Smith, John. “A Study.” *Journal of Things*, 2020, p. 9"). That is the text the promoted footnote will carry. Typst offers no note-form rendering that avoids minting a footnote; accept this trade-off.
- Typst built-in note-class styles (verified each mints `doc-noteref`): `chicago-notes`, `chicago-shortened-notes`, `chicago-fullnotes`, `turabian-fullnote-8`, `modern-humanities-research-association`. Not note-class: `chicago-author-date` (core's default), `turabian-author-date`, `ieee`, `apa`, `mla`, `harvard-cite-them-right`.
- Core numbers footnotes by walking the RAW markup for the marker its `#footnote` emits: `#let footnote(body) = [#metadata((rookery-fn: body))<rkfn>]` (`rg -n 'rookery-fn: body' core/0.1.1/src`, one hit, idea.typ). Every renderer funnels through `_footnoted(body)` in bib.typ (`rg -n '^#let _footnoted' core/0.1.1/src`, one hit). Its callers: idea.typ ×2, window.typ ×1, transclusion.typ ×5, `.marrow.typ` ×1. So one rewrite at the top of `_footnoted` covers idea cards, windows, transclusions and minted pages.
- `_number-footnotes(node, next, mint)` (`rg -n '^#let _number-footnotes' core/0.1.1/src`, one hit, pure.typ) is the existing generic content-tree REBUILDER. Model the new walker on it: the same `children`/`body`/`child` cases, `_relabel` (pure.typ) to reattach labels, and a stop at an IK/WK figure (`#let IK`, `#let WK` in pure.typ). pure.typ must not import state.typ, so the new walker goes in bib.typ, which imports both base.typ (re-exporting pure.typ) and state.typ.
- `_bib-keys()` (state.typ) returns the bibliography's keys and must be called inside `context`. `_cite-scan` (bib.typ) treats every `ref` as a cite, so a `ref` pointing at another note's label must be told apart by `str(node.target) in _bib-keys()`.

## Steps

1. **A `"notes"` citations mode.** In `core/0.1.1/src/template.typ`:
   - Find the assert: `rg -n 'citations == auto or citations == "vertical"' core/0.1.1/src` (one hit). Add `or citations == "notes"`, and update its message to list `"notes"`.
   - Just above `#let rookery(`, add a module-level constant `#let _NOTE-STYLES = ("chicago-notes", "chicago-shortened-notes", "chicago-fullnotes", "turabian-fullnote-8", "modern-humanities-research-association")`, with a one-line comment saying these are Typst's built-in note-class styles.
   - Find `rg -n 'if citations == auto \{ "vertical" \}' core/0.1.1/src` (one hit, inside `rookery()`, after `bib-args` is computed). Make `auto` resolve to `"notes"` when `bib-args != none and bib-args.named().at("style", default: none) in _NOTE-STYLES`, and to `"vertical"` otherwise. Explicit values pass through unchanged. Rewrite the comment above it to match.
   - In the doc banner above `#let rookery(` (find `rg -n 'of `footnotes:`: `auto` \(the default\) is vertical' core/0.1.1/src`), add a short paragraph. `"notes"` turns every normal-form citation into one of the note's own footnotes, holding the full reference, so it follows `footnotes:`. `auto` picks it when `style:` names one of the built-in note styles. A project with its own note-class `.csl` sets `citations: "notes"` itself.
2. **Promote citations to footnotes.** In `core/0.1.1/src/bib.typ`, add `#let _promote-cites(node, keys)` above `_footnoted`. It rebuilds `node` like `_number-footnotes` does (no counter threading needed; return the rebuilt node). It replaces:
   - a `ref` node whose `str(node.target) in keys` with `footnote(cite(node.target, supplement: <node.supplement, or omit when it is auto/none>, form: "full"))`;
   - a `cite` node whose `node.form == "normal"` and `str(node.key) in keys` with the same shape, using `node.key`.

   Use the package's own `footnote` (the `rookery-fn` metadata marker; build `[#metadata((rookery-fn: ..))<rkfn>]` directly if importing `footnote` into bib.typ would be circular). It must NOT descend into any `metadata` node, so an author's `#footnote[..]` payload is left alone, nor into an IK/WK figure, so a nested idea or window promotes its own when its own `_footnoted` runs. Then change `_footnoted(body)` so that, inside a `context`, it reads `_citation-mode.get()`. When that is `"notes"`, it runs `body = _promote-cites(body, _bib-keys())` before `_footnotes(body)`. Keep the existing function's statement structure: it relies on `_fn-block.step()` being a bare statement, per its own comment. The simplest way is to rename the current body to an inner helper and have `_footnoted` be `context { .. inner(body) }`.
3. **No duplicate trailing references in notes mode.** In `_footnoted`'s html branch, the `mint` closure passes `refs: _footnote-cite-keys(notes.at(n - 1))`. In `"notes"` mode pass `refs: ()` instead. A promoted footnote already IS the full reference, and an author's footnote gets its citations rendered in full inline (step 4).
4. **Safety net in `_margin-cite`.** In bib.typ, find `rg -n '^#let _margin-cite' core/0.1.1/src` (one hit). Inside its existing `context` branch, when `_citation-mode.get() == "notes"` and `it.form == "normal"`, return `cite(it.key, supplement: it.supplement, form: "full")` with NO margin span. This is for citations the walk cannot reach: inside an author's `#footnote`, or prose outside any `#idea`. Every other form, and every other mode, keeps today's behaviour. Apply the same notes-mode rule on the paged branch too, so no normal-form citation survives anywhere. Update the function's comment. The `form == "full"` recursion guard at its top stays first.
5. **Turn `demo/notes` into a passing fixture.** In `core/0.1.1/demo/notes/`:
   - Rewrite `rheo.toml`'s header comment: the fixture is `@rookery/core`'s coverage for note-style bibliographies, and the KNOWN-FAILING wording goes.
   - Add a `Justfile` copying `core/0.1.1/demo/sidenotes/Justfile`'s `build`/`check: clean build`/`clean` shape, with `check` running `./check.sh` only.
   - Extend `content/index.typ`. Keep the existing `citing-note` idea (a normal `@smith2020` plus a plain `#footnote`). Add one idea whose paragraph cites with a supplement (`@smith2020[p.~9]`). Add one whose `#footnote[..]` body itself cites `@smith2020`. Add one that links to `citing-note` with a bare `@` ref to its label, which must stay a note link: use `@idea:citing-note` with `#show ref: hyperlink`, the syntax `core/0.1.1/demo/rheo/content/relations.typ` uses (`rg -n "show ref: hyperlink" core/0.1.1/demo/rheo`).
   - Write `check.sh` (bash + inline python3, same style as `demo/sidenotes/check.sh`, exit non-zero on any FAIL). Over `build/html/index.html` AND the minted page for `citing-note` (`build/html/ideas/citing-note.html` — confirm the path after building), assert:
     - (a) no `role="doc-noteref"` and no `role="doc-endnotes"` anywhere;
     - (b) the mode marker reads `data-rookery-citations="notes"`;
     - (c) `citing-note` has two `data-rookery="fn-ref"` markers, each immediately followed by its `data-rookery="sidenote"` span, and one of those sidenotes contains `Smith`;
     - (d) the supplement idea's sidenote contains `p. 9`;
     - (e) no `data-rookery="sidenote-refs"` span anywhere, and the footnote-that-cites idea's sidenote contains `Smith` exactly once.

     Make `chmod +x check.sh`.
6. **CI.** In `.github/workflows/check.yml`, find `rg -n 'core sidenotes demo compiles and asserts' .github` (one hit). Add a sibling step right after it, `core notes demo compiles and asserts`, running `cd core/0.1.1/demo/notes && just check`.
7. **Correct the spike record.** `docs/spikes/note-style-bibliography.md` still contains claims the facts above contradict. Find each and fix or delete:
   - `rg -n 'keeps exactly one' docs/spikes` (the "one bibliography() per page" claim);
   - `rg -n 'Recommendation: an explicit' docs/spikes` (explicit-parameter-only advice, plus a guessed `"ieee"`/`"chicago-note"` list);
   - `rg -n 'preventing the bibliography' docs/spikes` (blames state-sourced args);
   - `rg -n 'emits once, state-independently' docs/spikes`.

   Replace the `## Implementation` section with a short description of what now ships: `citations: "notes"`, auto-detection by the built-in list, `_promote-cites` in `_footnoted`, the `_margin-cite` net, the `form: "full"` trade-off, and `demo/notes` as the fixture.

If an anchor does not hit, widen to the repo root; if still missing, stop and report rather than guess.

## Non-goals

- Do not restructure `_bib`, `_bib-call`, `_refs-block`, `_sweep-block` or `.marrow.typ`'s bibliography handling.
- Do not change the CSS: `"notes"` is not `"horizontal"`, so every citation-sidenote rule already stays off and References blocks stay visible, as they should.
- Do not try to reproduce the CSL's note-form text; `form: "full"` is accepted.
- Do not edit waterline or any other repository.

## VERIFY

```
cd core/0.1.1/demo/notes && just check
cd ../sidenotes && just check
cd ../rheo && just check
```

All three exit 0 with no `FAIL:` line. The last two prove the non-notes modes are untouched.