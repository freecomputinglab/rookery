---
id: rkdoc-document-import-free-and-note-style-bd16daff
short-id: bd
title: Document import-free and note-style footnotes
priority: 3
labels:
- feat-native-footnotes
deps: []
closed: true
closed-at: 2026-12-11T11:41:38+01:00
---
Touches: site/content/concepts.typ, site/content/reference.typ

## Precondition (human, before this bird flies)

This documents two `@rookery/core` changes made in the rookery repo (`/home/lox/code/_tangled/fcl.ohrg.org/rookery`):

- "Render note-style citations as core footnotes": a note-style bibliography such as `style: "chicago-notes"` turns every citation into a footnote.
- "Claim native footnotes inside ideas": Typst's own `#footnote` works inside an idea, with no `footnote` import.

The docs site is `site/` in rookery itself (`/home/lox/code/_tangled/fcl.ohrg.org/rookery`, on Tangled with only `main`), and it builds against this checkout's own packages (`site/rheo.toml`: `[packages.rookery] path = ".."`). So the site always documents the packages in the same commit, and there is no `dev` branch or GitHub resolution to wait for. Core 0.2.0 already claims a native `#footnote` written in an idea body (`core/0.2.0/src/pure.typ`, the comment around the footnote claim), so nothing has to land first.

## Goal

The Footnotes and Citations concepts, and the `#footnote` reference entry, describe the current behaviour:

1. Inside an idea, plain `#footnote[..]` just works. It is numbered per idea and listed in the idea's Footnotes block. Importing rookery's `footnote` is optional. Using Typst's own footnote is no longer an error.
2. The one exception: a footnote produced at layout time, inside a `context` block or by a show rule, is not claimed by the idea and lands in the page's endnotes.
3. A note-style bibliography (`chicago-notes`, `chicago-shortened-notes`, `chicago-fullnotes`, `turabian-fullnote-8`, `modern-humanities-research-association`) turns each citation into a footnote of the idea. It then shows wherever that idea's footnotes show, including the right margin when `footnotes: "horizontal"` is set. The footnote holds the work's full reference in bibliography form. A custom note-class `.csl` file opts in with `citations: "notes"`.

## Steps

1. **Footnotes concept.** In `site/content/concepts.typ`, inside `#concept("footnotes", title: [Footnotes])[` (`rg -n 'concept\("footnotes"' site/content`, one hit):
   - Replace the two sentences starting "So that rookery can track them correctly" and "(Using Typst's own `#footnote` will cause a compilation error.)" with: footnotes are written with Typst's ordinary `#footnote`, and rookery claims every one written in an idea's body.
   - In the code example below them, change `#import "@rookery/core:0.2.0": idea, footnote` to `#import "@rookery/core:0.2.0": idea`.
   - After the sentence starting "A footnote written outside an idea's context", add one sentence for point 2 of the Goal.
2. **Citations concept.** In the same file, inside `#concept("citations", title: [Citations])[` (`rg -n 'concept\("citations"' site/content`, one hit), add a short paragraph after the one ending "otherwise work the same as … Typst bibliographies]." covering point 3 of the Goal. Keep it to three or four sentences. Leave the existing numbering advice as is.
3. **`#footnote` reference entry.** In `site/content/reference.typ`, inside `#reference(<footnote-reference>, title: [`#footnote`])[` (`rg -n 'footnote-reference' site/content`), rewrite the first paragraph. Rookery's `#footnote` is equivalent to Typst's own inside an idea, and importing it is optional. It remains exported for projects that already import it. Drop the sentences about the import being needed in every file and about the build failing. Change the code example's import to `#import "@rookery/core:0.2.0": idea`. Keep the second paragraph ("Inside an idea, the enclosing idea claims the note …") unchanged.
4. Leave `site/content/_lib/prelude.typ`'s import line as is: importing `footnote` there stays valid.

Write in the site's existing register: short declarative sentences, second person, present tense.

## Non-goals

- Do not document `citations: "vertical"`/`"horizontal"` or `footnotes:` beyond the sentence the Goal calls for.
- Do not edit any other page or any other repository.

## VERIFY

From this repo's root:

```
cd site && rheo compile . --html
rg -c 'will cause a compilation error' site/content/concepts.typ
rg -n 'chicago-notes' site/content/concepts.typ
rg -n '"@rookery/core:0.2.0": idea, footnote' site/content/concepts.typ site/content/reference.typ
```

`rheo compile` succeeds. The first `rg` prints nothing