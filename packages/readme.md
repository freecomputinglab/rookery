# @rookery packages

Each directory here is one Typst package in the `@rookery` namespace, and all of them are built on `core`.

## Dependencies

```text
core
├── bibtex
├── events
│   └── courses
├── pinboard
├── search
├── slipshow
└── timeline
    └── todos        (also imports search, slipshow)
        └── cfps     (also imports timeline)
```

Every package imports `core` directly; the tree shows each package once, under its first parent, so it is not the only set of edges.

## Packages

- [bibtex](bibtex/): a BibTeX reader and a `#citation` note constructor for `@rookery/core` notes.
- [cfps](cfps/): a venue and its calls: deadline, portal, and what happened when one was answered.
- [core](core/): atomic, interlinked, transcludable notes for Typst, Zettelkasten-style and rheo-aware.
- [courses](courses/): one university course section as a note, stored as schema-checked JSON.
- [events](events/): notes that say when and where something takes place, with an `event` tag and a `#event` constructor.
- [pinboard](pinboard/): a board of draggable cards for arranging notes by hand.
- [search](search/): fuzzy search over notes, with a Typst primitive, a JSON index, and an embeddable search bar.
- [slipshow](slipshow/): an endlessly scrolling presentation over `@rookery/core` ideas.
- [timeline](timeline/): a dated lifecycle log for notes, with stages, ladders and a rail that draws them.
- [todos](todos/): todos, epics and a dependency DAG over notes.

The edges are declared in each package's `typst.toml` under `[tool.rookery.requires]` and enforced by `just check-versions`.
