---
id: rookery-give-swept-citation-notes-a-body-on-99282414
short-id: '992'
title: Give swept citation notes a body on deck slides
created-at: 2026-12-27T16:11:42+01:00
priority: 1
labels:
- austringer
- human
deps: []
closed: true
closed-at: 2026-12-27T16:15:29+01:00
---
A citation note minted by bibtex's `all()` sweep has an empty body. On a page, `idea-page-template` appends the record, but on a slipshow slide (e.g. the lineage deck in `examples/research/content/deck.typ`, `slipshow(tags: "lineage", ..)`) a swept note shows only its title and the record block, which reads thin as a presentation.

## Open decision

Whether and where to fix it:
- bibtex mints swept notes with a compact byline body (author, year, venue) so every view, slides included, has something to show;
- slipshow gains a hook for rendering a row with no body;
- leave it, and have the example write `citation(..)` bodies by hand for the notes the deck uses.

Touches: packages/bibtex/0.2.2/src/lib.typ or packages/slipshow/0.2.3/src/ (depends on the decision); examples/research/content/

**Done when.** The operator has picked an option and, if it means work, it is filed as a follow-up bird.
## Decision

Decided 2026-12-27: leave it. A swept citation note shows only its shortened title (`Author, *Title* (year)`) on a slide, and that is the intended default for slide decks. No follow-up work.