# examples/research

A small rheo project over `@rookery/core`, `bibtex`, `search` and `slipshow`:
six readings on hypertext and tools for thought, three ideas that cite them,
a search panel over the lot, and a deck of the lineage.

Build `search` and `slipshow` first (`just build` in each newest version dir);
they need their `dist/`. Then `just build` here compiles and runs `check.sh`.

| Page | Exercises |
| --- | --- |
| `content/references.typ` | `bibtex`'s `all()`: one note per entry in `references.bib`, each ending in its bibliographic record through `idea-page-template`. |
| `content/written.typ` | Hand-written `#idea` notes citing the minted ones with `@key`. |
| `content/index.typ` | `search`'s `#filter-panel` over every note. |
| `content/deck.typ` | `slipshow` over a tag query (`lineage`, from each entry's `keywords`), ordered by `citation-year`. |
| `content/_lib/template.typ` | The `search-modal` header, the shared `#show: rookery` and the bibliography. |
