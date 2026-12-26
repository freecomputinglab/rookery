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
Touches: packages/core/0.2.2/src/base.typ, packages/core/0.2.2/src/idea.typ, packages/core/0.2.2/src/bib.typ, packages/core/0.2.2/src/state.typ, packages/core/0.2.2/src/template.typ

## Status: parked until rheo's DOCX spike lands

**This bird is parked on purpose.** rheo (`/home/lox/code/_tangled/fcl.ohrg.org/rheo`) is gaining a `docx` output format. Two spike birds there are measuring the route first: "docx spike: ends-of-theory" and "docx spike: corpus sweep". Their findings land in rheo's `docs/spikes/docx-route.md`, and its "## Recommendations" section ends with **"What rookery must do under a `docx` target"**: the full list of rookery output the spike had to scrape away before pandoc could make a clean Word document. Before unparking, the operator checks the steps below against that list and amends them. A worker that finds this paragraph still here stops and reports instead of guessing.

**Paths (updated 2026-12-26).** Packages now live under `packages/`. Paths below name `packages/core/0.2.2`, the unreleased core that bird 94 ("Calendar sources keep undated todos via stamp") cuts. Core 0.2.0 and 0.2.1 are published and never edited. If 0.2.2 has been released by the time this flies, cut the next patch with `just bump core 0.2.2 <next>` and use that directory.

## Problem

rheo's `docx` format compiles each page to **HTML** with Typst, then turns that HTML into a `.docx`. Under it, `target()` and `sys.inputs.rheo-context.target` both read `"docx"`. Rookery's own target check, `#let _target()` in `packages/core/0.2.2/src/base.typ` (`rg -n '^#let _target' packages/core/0.2.2/src`, one hit), returns that `"docx"`.

Rookery has two kinds of branch today, and `"docx"` fits neither:

- **web branches**, written `_target() == "html" or _target() == "epub"`: 18 sites across 11 files of `packages/core/0.2.2/src` (`rg -n '_target\(\) == "html" or _target\(\) == "epub"' packages/core/0.2.2/src`), plus `if not (_target() == "html" or _target() == "epub") { return body }` in `ideate.typ`. These build idea cards, sidenotes, permalinks and the per-idea Footnotes block, all of which a Word document must **not** contain.
- **the paged fallback** (everything else), which `"docx"` currently falls into. It uses paged-only layout, which an HTML compile drops or warns about.

The spike found, on `nest/papers/ends-of-theory` built for HTML:
- every footnote reference is followed by a duplicate margin-note `<span class="idea-sidenote" data-rookery="sidenote">`;
- notes are listed in rookery's own `<li class="idea-footnote" data-rookery="footnote">` markup rather than Typst's;
- each idea is wrapped in card markup that pandoc renders as a three-column table.

rheo's DOCX writer handles only **Typst's own** footnote markup (`<sup role="doc-noteref">` plus `<section role="doc-endnotes">`), so rookery must emit plain Typst under `docx`.

## Steps

1. **Add a plain-render predicate** in `packages/core/0.2.2/src/base.typ`, right after `#let _target()`: `#let _docx() = _target() == "docx"`. (Not `_plain`: `pure.typ` already defines `_plain(c)` and `_plain-with`.) Its comment says this is a document headed for a word processor: Typst-native footnotes and bibliography, no web furniture.
2. **Footnotes become Typst's own.** `#let footnote(body) = [#metadata((rookery-fn: body))<rkfn>]` in `packages/core/0.2.2/src/idea.typ` (`rg -n 'rookery-fn: body' packages/core/0.2.2/src`) returns `std.footnote(body)` when `_docx()` is true, so the note goes to Typst's endnote section and never through rookery's renumbering walk.
3. **Ideas render as plain sections.** Where an idea body is laid out on the web branches (`idea.typ`, `state.typ`, `template.typ`), add a `_docx()` branch **before** the web check. It emits the idea's title as a heading at the idea's level, followed by its body, with no card, no permalink, no sidenote and no per-idea Footnotes block. Do not convert every one of the 18 sites. Only those that would otherwise put web furniture or rookery footnote markup into a `docx` compile, as listed by the spike's rookery section.
4. **Bibliography stays Typst's own.** In `packages/core/0.2.2/src/bib.typ`, check that `_docx()` reaches Typst's `bibliography` element unchanged (its HTML is `<section role="doc-bibliography">`), not a rookery-built list.
5. **Fixture:** add one idea with two footnotes and one citation to an existing demo under `packages/core/0.2.2/demo/`, and compile it with rheo's `--docx` plus the build's HTML debug output. If `rheo compile --help` does not list `--docx` yet, skip this step's assertion and say so in the landing message rather than faking the target. Assert that the HTML contains `role="doc-endnotes"` and no `data-rookery="sidenote"`.

## Related, not blocking

Parked bird 750, "Use native footnotes, own only their placement", wants authors writing Typst's own `#footnote` everywhere. This bird does that **only** under `docx`, where placement is the word processor's job, so it does not need 750's convergence fixes.

## Added by rheo's corpus sweep (17 documents)

The sweep (rheo `docs/spikes/docx-route.md`, "## Corpus sweep") found more rookery output to suppress under `docx`:
- **Citation sidenotes in author-date mode.** Under `citations = "author-date"` (long multi-page documents), `_margin-cite` in `packages/core/0.2.2/src/bib.typ` (its `_target() == "html"` branch) appends `<span class="idea-sidenote idea-sidenote-cite" data-rookery="sidenote" data-rookery-cite="cite">` holding the full reference after each in-text citation. Without scraping, the DOCX reads `(Minsky 2012, 2:41-3:28)Minsky, Yaron…`. Under `_docx()` emit the citation alone.
- **A References list per page.** Every idea page carries its own `<h2>References</h2>`; a multi-page document gets one per page (one document had 9). Under `docx` one bibliography per spine, at the end.
- **Slide material.** Documents using `with-slips` emit slide pages and `slide-marker` spans that must not reach a DOCX.
- **Heading levels** also jump from 2 to 4 in some documents.

## Non-goals

- Do not change behaviour under `html`, `epub` or paged output. Every new branch tests `_docx()` first and otherwise falls through unchanged.
- Do not touch `packages/core/0.1.0` or any package other than `packages/core/0.2.2`.
- Do not take on bird 750's refactor.

## VERIFY

- `rg -n '^#let _docx' packages/core/0.2.2/src/base.typ` finds one definition.
- `just test` in `packages/core/0.2.2` passes, and `just check-versions` at the repo root passes.
- If `--docx` exists: the new fixture's HTML compiled with a `docx` target contains `role="doc-endnotes"` and no `data-rookery="sidenote"`. The same fixture compiled with `--html` still contains `data-rookery="sidenote"` or `data-rookery="footnote"` (web behaviour unchanged).