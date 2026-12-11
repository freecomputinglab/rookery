---
id: rookery-keep-prose-citations-under-show-ref-e3bbe899
short-id: e3
title: Keep prose citations under show ref
priority: 3
labels:
- fix-paged-prose-citations
deps: []
closed: true
---
## The bug

A citation written in page prose OUTSIDE any `#idea` or `#window` renders as nothing at all — no marker, no text — and every bibliography after it lists no entries, only its heading. It happens on every target and every citation mode (`"notes"`, `"vertical"`, any CSL style), whenever `#show: rookery` runs with `refs: true`, which is the default. Passing `refs: false` makes it go away, which isolates the cause to the page-wide `show ref: hyperlink` rule.

It was found through waterline's paper PDFs (`rheo compile rookery --pdf --config rookery/writing/papers/hapoc-2026/pdf.toml` in `/home/lox/code/waterline`): a paper's paged build passes its body through un-minted, so all of its citations are prose citations, and every one of them vanished.

## Root cause

`hyperlink` in `core/0.1.1/src/hyperlink.typ`, installed by `rookery()` as `show ref: hyperlink.with(..)`, receives EVERY `ref` element, and a bare `@key` naming a bibliography entry is a `ref` too. The ligament support added an existence test before touching `it.element`:

```
rg -nF 'if query(label(id)).len() == 0' core/0.1.1/src
```

(one hit, `hyperlink.typ` line 103 at filing, inside the `if pos.len() == 1 and ... ref` arm of `hyperlink`). A bibliography key is not a label on any element, so `query(label(id))` is empty, the ligament registry has no record for it either, and the code falls through to the branch found by

```
rg -nF 'Neither resolvable here' core/0.1.1/src
```

(one hit, `hyperlink.typ` line 109, the `if rec == none` branch). That branch returns `it.element`. For a `ref` that resolved to a CITATION, `it.element` is `none`, so the show rule replaces the citation with empty content. The citation never reaches Typst's bibliography or `_margin-cite`, which is why the bibliography is empty too.

For a genuinely missing label, touching `it.element` panics with "label `<x>` does not exist in the document" (as the comment there says), so `none` is reachable ONLY for a citation. Returning `it` unchanged in that case hands the node back to Typst's own citation handling, exactly as `refs: false` does, and still panics on a typo. This was tested on a scratch copy of the package before filing: the citation and the bibliography entry both rendered, the typo still failed the compile, and `just test` in `core/0.1.1` still passed.

Rejected alternatives:
- Testing `id in _bib-keys()` (`state.typ`) instead. `_bib-keys()` only knows a bibliography handed to `rookery.with(bibliography: ..)` and misses a document that calls Typst's own `#bibliography` directly. The `it.element == none` test covers both.
- Testing a `citation` field on the `ref`. Typst 0.15 does not expose one: `it.fields()` on a citation `ref` holds only `target`.
- Running `_promote-cites` over the whole page. That is a larger change to the citation pipeline for what is a targeting bug in `hyperlink`.

## Steps

All paths are relative to the repository root, `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

1. Open `core/0.1.1/src/hyperlink.typ` and find the `if rec == none` branch with `rg -nF 'Neither resolvable here' core/0.1.1/src`. Its body is a comment followed by the bare expression `it.element`.
2. Replace that bare `it.element` with:

   ```
   if it.element == none { it } else { it.element }
   ```

   Extend the comment above it by one or two sentences: a `ref` that resolved to a bibliography citation has no element, so it is handed back unchanged for Typst's citation handling (and `_margin-cite`), whereas a genuine typo still panics when `it.element` is touched. Follow this repository's comment style (`CLAUDE.md`, "Comment style").
3. Add a paged regression fixture, `core/0.1.1/test/paged-cite.typ`. It imports `/src/lib.typ`, writes a tiny BibTeX entry inline with `bytes("@book{brooks1975, author = {Brooks, Frederick P.}, title = {The Mythical Man-Month}, publisher = {Addison-Wesley}, year = {1975}}")`, applies `#show: rookery.with(citations: "notes", bibliography: arguments(<those bytes>, style: "chicago-notes"))`, and writes one paragraph containing `@brooks1975` outside any `#idea`. Typst cannot assert on rendered text, so the fixture is checked by the recipe in step 4 through `pdftotext`. If `rookery.with` rejects any of these arguments, read its parameter checks in `core/0.1.1/src/template.typ` (`rg -nF 'must be an `arguments` value' core/0.1.1/src`) and adapt. Keep the fixture to that one paragraph.
4. Add a line to the `test:` recipe in `core/0.1.1/Justfile`, after the existing `typst compile` lines, that compiles the fixture to a temporary PDF and fails unless the text contains `Mythical Man-Month`. For example:

   ```
   typst compile --features html --root . test/paged-cite.typ /tmp/rookery-paged-cite.pdf && pdftotext /tmp/rookery-paged-cite.pdf - | grep -q 'Mythical Man-Month'
   ```

   Then add a short comment above it in the recipe's existing banner style saying what it guards. If `pdftotext` is not on `PATH`, add `poppler-utils` (nixpkgs `poppler_utils`) to the devShell in `flake.nix` rather than installing it any other way.

## Non-goals

- Do NOT touch `bib.typ`, `_margin-cite`, `_promote-cites` or `template.typ`. The fix is the one branch in `hyperlink.typ`.
- Do NOT edit `core/0.1.0`. Only `0.1.1` is live.
- Do NOT make a prose citation under `citations: "notes"` render as a FOOTNOTE. After this fix it renders inline as a full short note ("Brooks, The Mythical Man-Month."), which is `_margin-cite`'s documented safety net for citations outside an idea. Whether a paged build should promote prose citations to footnotes is a separate design question. Leave it alone and mention it in your landing report.
- Do NOT change the `query(label(id)).len() == 0` test or the ligament-registry branch.
- Do NOT touch anything in `/home/lox/code/waterline`. Its PDFs pick the fix up once the `dev` bookmark carries it, which is a human step.

## VERIFY

1. `cd core/0.1.1 && just test` exits 0, including the new `paged-cite` line.
2. Sanity-check that the fixture catches the bug: temporarily put the bare `it.element` back in step 2's branch, run `just test`, and see the `paged-cite` line fail. Then restore the fix and see `just test` pass again.
3. A genuine typo still errors: a scratch file outside the repository that imports `/src/lib.typ` under `#show: rookery` and writes `@nosuchlabel` fails `typst compile --features html --root <core/0.1.1 path> <file> /tmp/x.pdf` with "label `<nosuchlabel>` does not exist".
4. `bd status <this bird's id>` reports `in_flight` while the flight is open.

## Human follow-up after landing

waterline resolves `@rookery` from this checkout's `dev` branch (`[packages.rookery] branch = "dev"` in its `pdf.toml` files), so its paper PDFs only pick up the fix once `dev` carries the landed commit. That bookmark move is the operator's job, not the worker's. Afterwards, run `rheo compile rookery --pdf --config rookery/writing/papers/hapoc-2026/pdf.toml --build-dir /tmp/hapoc` from `/home/lox/code/waterline`. `pdftotext /tmp/hapoc/pdf/rookery.pdf -` should then show the citations and a non-empty Bibliography.

Touches: core/0.1.1/src/hyperlink.typ, core/0.1.1/test/paged-cite.typ, core/0.1.1/Justfile