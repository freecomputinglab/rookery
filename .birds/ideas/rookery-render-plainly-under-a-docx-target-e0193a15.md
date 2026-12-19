---
id: rookery-render-plainly-under-a-docx-target-e0193a15
short-id: e0
title: Render plainly under a docx target
created-at: 2026-12-19T13:16:19+01:00
priority: 3
labels:
- feat-docx
- parked
deps: []
closed: false
---
Touches: core/0.2.0/src/base.typ, core/0.2.0/src/idea.typ, core/0.2.0/src/bib.typ, core/0.2.0/src/state.typ, core/0.2.0/src/template.typ

## Status: parked until rheo's DOCX spike lands

**This bird is parked on purpose.** rheo (`/home/lox/code/_tangled/fcl.ohrg.org/rheo`) is gaining a `docx` output format. Two spike birds there are measuring the route first: "docx spike: ends-of-theory" and "docx spike: corpus sweep". Their findings land in rheo's `docs/spikes/docx-route.md`, and its "## Recommendations" section ends with **"What rookery must do under a `docx` target"**: the full list of rookery output the spike had to scrape away before pandoc could make a clean Word document. Before unparking, the operator checks the steps below against that list and amends them. A worker that finds this paragraph still here stops and reports instead of guessing.

**Confirmed by the operator (2026-12-19): `core/0.2.0` is published at releases.ohrg.org, so this bird starts with a version bump.** For reference: the root `Justfile`'s `bump` recipe warns that an edit to an already-released directory can never be published again. If it has, bump first (`just bump core 0.2.0 <next>`), and every `core/0.2.0` path below moves to the new directory.

## Problem

rheo's `docx` format compiles each page to **HTML** with Typst, then turns that HTML into a `.docx`. Under it, `target()` and `sys.inputs.rheo-context.target` both read `"docx"`. Rookery's own target check, `#let _target()` in `core/0.2.0/src/base.typ` (`rg -n '^#let _target' core/0.2.0/src`, one hit), returns that `"docx"`.

Rookery has two kinds of branch today, and `"docx"` fits neither:

- **web branches**, written `_target() == "html" or _target() == "epub"`: 19 sites across 11 files of `core/0.2.0/src` (`rg -n '_target\(\) == "html" or _target\(\) == "epub"' core/0.2.0/src`), plus `if not (_target() == "html" or _target() == "epub") { return body }` in `ideate.typ`. These build idea cards, sidenotes, permalinks and the per-idea Footnotes block, all of which a Word document must **not** contain.
- **the paged fallback** (everything else), which `"docx"` currently falls into. It uses paged-only layout, which an HTML compile drops or warns about.

The spike found, on `nest/papers/ends-of-theory` built for HTML:
- every footnote reference is followed by a duplicate margin-note `<span class="idea-sidenote" data-rookery="sidenote">`;
- notes are listed in rookery's own `<li class="idea-footnote" data-rookery="footnote">` markup rather than Typst's;
- each idea is wrapped in card markup that pandoc renders as a three-column table.

rheo's DOCX writer handles only **Typst's own** footnote markup (`<sup role="doc-noteref">` plus `<section role="doc-endnotes">`), so rookery must emit plain Typst under `docx`.

## Steps

1. **Add a plain-render predicate** in `core/0.2.0/src/base.typ`, right after `#let _target()`: `#let _plain() = _target() == "docx"`. Its comment says this is a document headed for a word processor: Typst-native footnotes and bibliography, no web furniture.
2. **Footnotes become Typst's own.** `#let footnote(body) = [#metadata((rookery-fn: body))<rkfn>]` in `core/0.2.0/src/idea.typ` (`rg -n 'rookery-fn: body' core/0.2.0/src`) returns `std.footnote(body)` when `_plain()` is true, so the note goes to Typst's endnote section and never through rookery's renumbering walk.
3. **Ideas render as plain sections.** Where an idea body is laid out on the web branches (`idea.typ`, `state.typ`, `template.typ`), add a `_plain()` branch **before** the web check. It emits the idea's title as a heading at the idea's level, followed by its body, with no card, no permalink, no sidenote and no per-idea Footnotes block. Do not convert every one of the 19 sites. Only those that would otherwise put web furniture or rookery footnote markup into a `docx` compile, as listed by the spike's rookery section.
4. **Bibliography stays Typst's own.** In `core/0.2.0/src/bib.typ`, check that `_plain()` reaches Typst's `bibliography` element unchanged (its HTML is `<section role="doc-bibliography">`), not a rookery-built list.
5. **Fixture:** add one idea with two footnotes and one citation to an existing demo under `core/0.2.0/demo/`, and compile it with rheo's `--docx` plus the build's HTML debug output. If `rheo compile --help` does not list `--docx` yet, skip this step's assertion and say so in the landing message rather than faking the target. Assert that the HTML contains `role="doc-endnotes"` and no `data-rookery="sidenote"`.

## Related, not blocking

Parked bird 75, "Use native footnotes, own only their placement", wants authors writing Typst's own `#footnote` everywhere. This bird does that **only** under `docx`, where placement is the word processor's job, so it does not need 75's convergence fixes.

## Out of this repo: human follow-up in waterline

`/home/lox/code/waterline/rookery` has no birds project, so these are for the operator:
- `_lib/templates/paper.typ`'s `#let paper-as-idea` branches on `let paged = target() == "paged"`. That is the standard Typst `target()`, which reads `"html"` in a DOCX compile, since a module does not see rheo's per-page polyfill. Under `docx` it should take the paged branch's structure (the paper's body as is, not minted into ideas) while still emitting the bibliography. It needs to read rheo's target, e.g. via `sys.inputs.at("rheo-context", default: (:)).at("target", default: none)`.
- The site chrome (`<header class="site-header">`, the theme switcher, the search modal, the `idea-footer`) comes from waterline's own page template and must not render under `docx`.
- `_lib/templates/technophany.docx` is a ready pandoc reference document with double-spaced body styles (`w:line="480"`), and is the natural `[docx] reference_doc` for papers.
- **Found by rheo's ends-of-theory DOCX spike (`docs/spikes/docx-route.md` in rheo):** the paper's `#word-count(total => [*Word count:* #total.words. …])` wrapper in `nest/papers/ends-of-theory/index.typ` prints a "Word count: 8228." paragraph at the top of the body, which a submission DOCX should not carry. Hide it under `docx` (or under every non-paged target), wherever `word-count` is used across `nest/papers/`.
- **Heading levels skip in the web branch:** `paper-as-idea`'s `set heading(offset: 1)` puts the paper's sections at `h3` under an `h1` idea title, with References at `h2`. Word would show Heading 1 then Heading 3. Under `docx` the paper's own `= Section` headings should stay at level 1 (the paged branch's structure gives that for free).

## Added by rheo's corpus sweep (17 waterline documents)

The sweep (rheo `docs/spikes/docx-route.md`, "## Corpus sweep") found more rookery output to suppress under `docx`, beyond the ends-of-theory list above:
- **Citation sidenotes in author-date mode.** Under `citations = "author-date"` (dissertation c0, c5, a paper), `_margin-cite` in `core/0.2.0/src/bib.typ` (its `_target() == "html"` branch) appends `<span class="idea-sidenote idea-sidenote-cite" data-rookery="sidenote" data-rookery-cite="cite">` holding the full reference after each in-text citation. Without scraping, the DOCX reads `(Minsky 2012, 2:41-3:28)Minsky, Yaron…`. Under `_plain()` emit the citation alone.
- **A References list per page.** Every idea page carries its own `<h2>References</h2>`; a multi-page document gets one per page (c5: 9). Under `docx` one bibliography per spine, at the end.
- **Slide material.** Papers using `with-slips` (basel-hapop, london-hm, the-machine, unimore, c0) emit slide pages and `slide-marker` spans that must not reach a DOCX.
- **Heading levels** also jump from 2 to 4 in c0, c4 and forensic-computation, not only the h1/h3 skip noted above.

Waterline follow-up (human, no birds project there): `<paper>/submission.typ` registers its notes only when `target() == "paged"`, so any HTML-family build of it panics with `@rookery/core: #idea-body unknown note 'idea:bio-short'`. It must register them for `docx` too.

## Non-goals

- Do not change behaviour under `html`, `epub` or paged output. Every new branch tests `_plain()` first and otherwise falls through unchanged.
- Do not touch `core/0.1.0` or any package other than `core/0.2.0`.
- Do not take on bird 75's refactor.

## VERIFY

- `rg -n '^#let _plain' core/0.2.0/src/base.typ` finds one definition.
- `just test` in `core/0.2.0` passes, and `just check-versions` at the repo root passes.
- If `--docx` exists: the new fixture's HTML compiled with a `docx` target contains `role="doc-endnotes"` and no `data-rookery="sidenote"`. The same fixture compiled with `--html` still contains `data-rookery="sidenote"` or `data-rookery="footnote"` (web behaviour unchanged).