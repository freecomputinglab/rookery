# Elderfield Community Garden

One small, invented rookery that uses all ten `@rookery` packages together.
`just build` compiles it; `just watch` serves it. The packages' `dist/` must
exist first, so build `search`, `todos`, `slipshow` and `pinboard` before it.

| page | exercises |
| --- | --- |
| `_lib/` | the hub importing all ten, the per-page prelude, the `rookery` show rule |
| `index.typ` | `core` notes, `search` (`filter-panel`, the header `search-modal`), `todos` (`todo-table`) |
| `beds.typ`, `soil.typ` | dated notes (`timeline`), citations (`bibtex`), tags |
| `work.typ` | `todos`: todos, dependencies, a `todo-slipshow` deck |
| `meetings.typ` | `events` (`meetings`) |
| `calls.typ` | `cfps` (a venue, two calls, the panel) |
| `board.typ` | `pinboard` over a tag's notes |
| `deck.typ` | `slipshow` built from a tag query |
| `history.typ` | `timeline` (`timeline-view`, `timeline-upcoming`) |

To copy it out of this repo, replace `[packages.rookery]`'s `path = "../packages"` in
`rheo.toml` with:

```toml
[packages.rookery]
releases = "fcl.ohrg.org/rookery"
```
