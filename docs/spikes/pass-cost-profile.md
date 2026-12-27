# Spike: where a large site's cold build spends its time, per pass

**Verdict:** core's recursive content walks take most of the build's time in
every pass. They run over note bodies on 33 threads, and the heaviest of them
runs again in passes 3 and 4. Pass 1 (31% of wall time) is link extraction:
`_outbound` and `_outbound-tag-selectors` in `links.typ` each walk every body,
descending through every field, plus `_footnotes`/`_field-parts` in
`pure.typ` and `_strip-labelled` in `transclusion.typ`. Pass 2 (19%) is
citation work in `bib.typ`: `_promote-cites`, plus `_cite-scan` under
`_own-cited-keys`. Passes 3 and 4 (48% between them) are led by
`_number-footnotes` in `pure.typ`, which runs inside `_footnoted-inner`'s
`context` blocks and is re-run every pass. Behind it come Typst's own
`bibliography` element (25% of pass 4's self time, reached through the
citations footnote side notes render), a linear spine scan in
`_is-vertebra` (695,712 calls in pass 4), and `ideas()` row building called by
`@rookery/todos`'s graph. Search, windows and the registry are not where the
time goes.

**Read with:** self-time share does not predict wall-time savings here, because Typst memoizes closure calls and the shares are summed over 33 threads. `waterline-compile.md` measured fixes for these cost centres: the `_outbound` walks and `_promote-cites` saved about nothing once removed or narrowed, while the `_number-footnotes` hoist, the tagged `todos()` query and the `_is-vertebra` set lookup gave the measurable gains. Treat this ranking as where the calls happen, not as a to-do list.

## Setup

The site is a 2,453-page rookery, built against this checkout's newest
package versions (core 0.2.2, search 0.2.3, todos 0.2.3, and the rest)
through `[packages.rookery] path =`.

- Reference, uninstrumented: `2453 page(s), 52.2 MB in 30.2s (+1758 asset(s)) — typst-compile 30.0s`.
- Instrumented with `--timings`: `typst-compile 50.8s`. The trace is
  8.3 GB, with 58,542,356 events on 33 threads.
  `pass-cost-profile.py` reads it in 219s and 226 MB.

| Pass | Wall | Share of wall | Summed thread time |
| --- | --- | --- | --- |
| 1 | 14.38s | 31.5% | 437s |
| 2 | 8.67s | 19.0% | 265s |
| 3 | 13.30s | 29.2% | 209s |
| 4 | 8.43s | 18.5% | 193s |
| 5 | 0.81s | 1.8% | 13s |

The wall times are instrumented, and run about 1.7× an uninstrumented build.
The shares are what carries over.

## Two facts about the trace

- **It is multi-threaded.** Events from many `tid`s interleave, so the
  analyzer keeps a separate stack per thread. A frame whose work runs on
  other threads keeps its waiting time as self time. That inflates
  scheduling events (`bundle`, `realize`) but not the per-line `func call`
  rows. Shares below are of a pass's summed self time.
- **Package line numbers are 5 lines low.** For every hot row checked, the
  trace's `line` minus 5 is the function's `#let` line. For example,
  `bib.typ:47` is `#let _cite-scan` at line 42, and `pure.typ:761` is
  `#let _number-footnotes` at 756. Every site below is quoted with the
  offset already applied. Do not read trace line numbers straight against
  the source.

## Top sites, per pass (self time, share of the pass)

**Pass 1.** `func call` takes 83.5% of the pass and `for loop` 8.5%.

| Share | Site | What it is |
| --- | --- | --- |
| 8.4% | `pure.typ:615` `_footnotes` | collects a body's footnote payloads |
| 6.0% | `links.typ:37` `_outbound` | link targets of a body; recurses through `node.fields()` (`links.typ:86`) |
| 6.0% | `links.typ:102` `_outbound-tag-selectors` | a second full walk of the same bodies, also through `node.fields()` (`links.typ:124`) |
| 5.8% | `transclusion.typ:424` `_strip-labelled` | strips labels from a copied body |
| 3.7% | `pure.typ:604` `_field-parts` | per-node field lookup used by the walks |

By file: `pure.typ` 33.6%, `links.typ` 27.1%, `transclusion.typ` 11.2%,
`ideate.typ` 10.6%. Inclusively, `_footnotes`, `_outbound` and
`_outbound-tag-selectors` each cover more than half the pass. `#idea`'s
registration `context` at `idea.typ:386` covers 40.6% over 1,605 calls,
one per note.

**Pass 2.** `bib.typ` takes 59.2% of the pass.

| Share | Site | What it is |
| --- | --- | --- |
| 16.9% | `bib.typ:281` `_promote-cites` | rewrites citations into footnote markers; called by `_footnoted` on every body when the citation mode is `notes` |
| 13.0% | `bib.typ:42` `_cite-scan` | citation keys of a body, under `_own-cited-keys` (`bib.typ:98`, 2,453 calls) |
| 6.4% | `pure.typ:756` `_number-footnotes` | numbers footnote markers inside `_footnoted-inner`'s `context` |

**Pass 3.** `func call` takes 70.0% and Typst's `bibliography` element 6.7%.

| Share | Site | What it is |
| --- | --- | --- |
| 16.8% | `pure.typ:756` `_number-footnotes` | 164,386 calls; 111.6% inclusive (recursive) |
| 3.6% | `data.typ:354` | the row-building `.map` inside `ideas()` (`data.typ:307`); 43 calls of `ideas()` cover 12.9% |
| — | `todos/graph.typ:30` `todos()`, `:74` `todo-graph` | the callers of most of those `ideas()` calls; 8.2% and 6.7% inclusive |

**Pass 4.** `func call` takes 53.8%, `bibliography` 24.7% and `cite-group` 6.9%.

| Share | Site | What it is |
| --- | --- | --- |
| 24.7% | Typst `bibliography` element | citation rendering in footnote side notes: `_fn-side` inside `_footnoted-inner`'s HTML `context` (`bib.typ:395`, 24.0% inclusive over 372 calls) |
| 12.0% | `pure.typ:756` `_number-footnotes` | 99,315 calls; 87.1% inclusive |
| 6.6% | `base.typ:88` in `_is-vertebra` | `_rheo-spine-flat().any(..)`: a linear scan of 2,453 vertebrae per call, 695,712 calls |
| 4.8% | `data.typ:354` | `ideas()` row building again |

## Why these sites cost what they do

- **The walks visit every node of every body, more than once.**
  `_outbound` and `_outbound-tag-selectors` are separate recursions over the
  same body. Both descend through `node.fields()`, which visits every field
  of every node, where the other walks follow only children, body, child and
  `_field-parts`. `_footnotes`, `_cite-scan`, `_promote-cites` and
  `_number-footnotes` are each another full walk.
- **`_number-footnotes` sits inside `context`.** `_footnoted-inner` calls it
  inside `context { let b = _fn-block.get().first(); .. }`, with a mint
  closure capturing `b` and `notes`. Each pass re-evaluates that `context`,
  and the walk with it: 164k calls in pass 3 and 99k in pass 4, after it
  already ran in pass 2. The walk's output depends on `b` only at the marker
  nodes it replaces.
- **`_promote-cites` runs on every body in `notes` mode**, carrying the full
  key list from `_bib-keys()`, whether or not the body cites anything.
- **`_is-vertebra` is quadratic in spine size.** Each call rebuilds nothing
  but scans the whole flat spine, and it is called per bind and per link
  across 2,453 pages.

## Follow-up experiments (not filed)

Each is one change, measured against the reference above with `--iterations`
and a plain timing build.

1. **Make `_is-vertebra` a set lookup.** Build a dictionary of vertebra
   handles once, as a module-level `let` over `_rheo-spine-flat()`, and test
   membership. Expected: most of pass 4's 6.6%, plus whatever the same scan
   costs in other passes.
2. **Fuse `_outbound` and `_outbound-tag-selectors` into one walk** that
   returns both lists, and descend through children/body/child and
   `_field-parts` rather than every `node.fields()` entry. Expected: up to
   half of their combined 12% of pass 1, more if the field walk is the bulk.
   Check that output is byte-identical: a field the narrower descent skips
   must not carry links.
3. **Hoist `_number-footnotes` out of `context`.** Walk once outside, keyed on
   the body alone, and have each marker it mints carry its own small
   `context` that reads `_fn-block` for `b`. The per-pass work then shrinks
   from a walk of the body to one read per marker. Expected: most of the
   walk's 17% of pass 3 and 12% of pass 4.
4. **Skip `_promote-cites` on bodies with no citations.** Gate it on a cheap
   test, such as `_own-cited-keys` already being empty for that body, or
   carry a has-citations flag on the registry record from registration.
   Expected: most of pass 2's 16.9% on a site where most notes cite nothing.
5. **Find what the side-note citations cost.** Typst's `bibliography`
   element is 25% of pass 4, reached from `_fn-side`'s citation rendering
   in `_footnoted-inner`. Check whether each side note formats its
   citations through its own `bibliography`/`cite` machinery, and whether
   formatting each key once per build and reusing the result would do.
6. **Cache `ideas()` rows for `@rookery/todos`.** `todos()` and `todo-graph`
   call `ideas()` 43 times between them. A memoized row set, or rows passed
   in once, would remove the repeated map (3.6% to 4.8% of passes 3 and 4).

## Reproducing

```bash
rheo compile <site> --html --build-dir /var/tmp/b --timings /var/tmp/trace.json
python3 -I docs/spikes/pass-cost-profile.py /var/tmp/trace.json --top 25
```

Write the trace to a disk-backed directory with plenty of free space: this
site's is 8.3 GB. Subtract 5 from each package line the script prints.
