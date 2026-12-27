# examples/project

A small rheo project for planning a paper, over `@rookery/core`, `todos`,
`timeline`, `cfps`, `events`, `pinboard`, `search` and `slipshow`: a
submission epic with dependent todos, the conference call it answers, the
advisor and co-author meetings, and a deck that walks the todo graph. It
echoes `examples/research`, whose readings are the paper's subject.

Build `search`, `todos`, `slipshow` and `pinboard` first (`just build` in each
newest version dir); they need their `dist/`. Then `just build` here compiles
and runs `check.sh`.

| Page | Exercises |
| --- | --- |
| `content/_lib/` | The hub importing the packages, the per-page prelude, the `cfps` factory and the `meetings` factory. |
| `content/index.typ` | `todos`' `#todo-table` with ready and blocked pills, and `search`'s `#filter-panel`. |
| `content/work.typ` | `todo`s with `descends:` dependencies and a deadline. |
| `content/calls.typ` | `cfps`: a venue, two calls and the panel. A cfp is a todo, so it joins the same table. |
| `content/meetings.typ` | `events`' `#meeting`, with people as notes. |
| `content/history.typ` | `timeline`'s `timeline-view-of` and `timeline-upcoming`. |
| `content/board.typ` | `pinboard` over a tag's notes. |
| `content/deck.typ` | `todo-slipshow`: the todo graph as a deck. |

To copy it out of this repo, replace `[packages.rookery]`'s
`path = "../../packages"` in `rheo.toml` with
`releases = "fcl.ohrg.org/rookery"`.
