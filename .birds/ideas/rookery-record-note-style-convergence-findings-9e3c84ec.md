---
id: rookery-record-note-style-convergence-findings-9e3c84ec
short-id: 9e
title: Record note-style convergence findings
priority: 3
labels:
- spike-note-style-bibliography
deps: []
closed: true
---
Touches: docs/spikes/note-style-bibliography.md

## Goal

`docs/spikes/note-style-bibliography.md` records why a note-style bibliography (e.g. `style: "chicago-notes"`) fails under `@rookery/core`. Follow-up experiments narrowed the cause further and changed the recommended fix. Rewrite the record so it states those findings and the new recommendation. This bird edits that one markdown file only.

## Findings to record (verified at filing with `typst 0.15.1`, `typst compile --features html --format html`, one `refs.bib` entry `smith2020`)

Put these in a new section titled `## What converges and what does not`, as a table or list, with the one-line Typst snippet for each case:

1. Converges: a literal `#bibliography(bytes(read("refs.bib")), style: "chicago-notes")`, placed before or after the citation, with or without `#context` around it.
2. Converges: two literal note-style bibliographies in one document, each claiming the citations before it. Core's per-idea positional partition is not itself the problem.
3. Converges: `#context { let _ = s.get(); bibliography(<literal args>) }`, a context block that reads an updated state but emits the bibliography the same way every time.
4. Converges: a literal-args bibliography whose sibling is a context-dependent element, e.g. `#context html.elem("span", attrs: ("data-x": str(s.get())))` then the bibliography.
5. Fails (`error: failed to determine link anchor`): the bibliography's arguments come from an updated state, as in `#context bibliography(..s.get())` or `..s.final()`. Core's `_bib-call` (bib.typ) does exactly this.
6. Fails: the bibliography's PRESENCE depends on an updated state, as in `#context { if s.get() == 1 { bibliography(..) } }`.
7. Fails: a context-dependent wrapper AROUND the bibliography, as in `#context html.elem("div", attrs: ("data-x": str(s.get())), bibliography(..))`.
8. **Converges even with cases 5–7's state plumbing: no citation is left in a form that makes Typst mint a native footnote.** A `show cite` rule that re-emits every citation as `cite(it.key, supplement: it.supplement, form: "full")` makes this compile cleanly: state-sourced args, a state gate, and a state-dependent `html.elem` wrapper, all at once. The failing link is the anchor of the footnote Typst auto-mints for a normal-form note-style citation. With no such footnote there is nothing to converge.
9. A citation written INSIDE a `#footnote[..]` under a note style mints a SECOND, nested native footnote. Typst does not special-case citations already in a note.
10. A `show footnote: it => ..` rule does see Typst's auto-minted note footnotes (their `it.body` is the note-form text), but Typst still emits its own `<section role="doc-endnotes">`. Core numbers footnotes by walking the raw markup for its own `#footnote` markers, and an auto-minted footnote never appears in that walk. That is why a note-style citation on `http://localhost:3000/ideas/26w25.html` (waterline) shows as a native endnote at the page end, not a margin note.
11. Typst built-in styles that are note-class (each mints `doc-noteref`): `chicago-notes`, `chicago-shortened-notes`, `chicago-fullnotes`, `turabian-fullnote-8`, `modern-humanities-research-association`. Checked and NOT note-class: `chicago-author-date`, `turabian-author-date`, `harvard-cite-them-right`, `ieee`, `apa`, `mla`.

Also correct the file's own claims where these contradict it. The section "What actually removes the convergence error" attributes the error to per-idea state reads "spending the budget". Case 8 shows the state reads are harmless once no native note footnote exists. The "Recommendation" and "Breakdown" sections recommend collapsing to one bibliography per page, which case 2 shows is unnecessary.

## New recommendation (replace the Recommendation and Breakdown sections)

Core never lets Typst mint a native footnote for a citation. Under a note-style bibliography, core treats each prose citation as one of its OWN footnotes, holding `cite(key, supplement: .., form: "full")`. That footnote then follows `footnotes:` like any other: a margin note under "horizontal", the Footnotes block under "vertical". Triggering: `citations: auto` resolves to a new `"notes"` value when the configured `style:` is one of the built-in note styles in finding 11, and a project using a custom note-class `.csl` sets `citations: "notes"` explicitly. Known trade-off: `form: "full"` renders the bibliography-entry form ("Smith, John. “A Study.” …, p. 9"), not the CSL's note form ("John Smith, “A Study,” …"). Typst exposes no note-form rendering that avoids minting a footnote. The breakdown is one implementation bird: "Render note-style citations as core footnotes".

## Steps

1. Read the whole file first.
2. Add the section above after "Correction to the filing recon".
3. Edit the "What actually removes the convergence error" section so it no longer claims the state reads are the cause. Keep its scratch-restructuring result as history of what was tried, in one short paragraph.
4. Replace "Recommendation" and "Breakdown into implementation birds (not filed)" with the new recommendation.
5. Keep the "Which layer owns each part" section, amended: core owns the fix because core decides whether Typst ever mints a native note footnote.

## Non-goals

- Do not edit any file other than `docs/spikes/note-style-bibliography.md`.
- Do not change code or demos.
- Do not name birds or bird ids in the document.

## VERIFY

```
rg -n '## What converges and what does not' docs/spikes/note-style-bibliography.md
rg -n 'modern-humanities-research-association' docs/spikes/note-style-bibliography.md
rg -n 'citations: "notes"' docs/spikes/note-style-bibliography.md
```

Each prints at least one hit.