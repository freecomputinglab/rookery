---
id: rookery-profile-waterline-compilation-to-its-b9861065
short-id: b98
title: Profile waterline compilation to its heart
created-at: 2026-12-26T18:49:13+01:00
priority: 4
labels:
- perf-cold-build
deps: []
closed: true
closed-at: 2026-12-27T12:18:48+01:00
---
## Goal

Get to the heart of why a large real rookery takes ~30s to compile cold (and ~10s to rebuild), and turn that into a ranked list of PROVEN speed-ups. "Proven" means each one is prototyped, measured, and checked to give byte-identical HTML. This is a spike with prototypes. The deliverable is a written report with the measurements and a fenced diff for each prototype. Package code does not land here; the operator files the winners as their own birds.

Everything already known is below. Do not re-measure what is settled; start from it.

## The site and the harness

- **Site:** `~/code/waterline/rookery`, 2,453 output pages, 1,604 index rows, 884 `.typ` files, 1,608 minted note pages. It is on this repo's newest package versions: core 0.2.2, search 0.2.3, slipshow 0.2.3, bibtex 0.2.2, todos 0.2.3, timeline 0.2.2, pinboard 0.2.3, events 0.1.1, cfps 0.2.3. It resolves `@rookery` through `[packages.rookery] path = "/home/lox/code/_tangled/fcl.ohrg.org/rookery/packages"` in its `rheo.toml`, which is the nest, NOT your flight.
- **Build a copy against your flight.** Never edit the original:
  ```bash
  rsync -a --exclude build ~/code/waterline/rookery/ /var/tmp/wc-site/
  sed -i 's#^path = .*#path = "<FLIGHT>/packages"#' /var/tmp/wc-site/rheo.toml
  rheo compile /var/tmp/wc-site --html --input today=2026-12-26 --build-dir /var/tmp/wc-build
  ```
  Take timings from rheo's summary line (`typst-compile Ns`), on a plain build. `--iterations` (per-pass times and the pass count) and `--timings <file>` (a trace) both slow the compile, so never report their wall time. To make a prototype, edit a COPY of the packages (`rsync -a --exclude node_modules <FLIGHT>/packages/ /var/tmp/wc-pkgs/`) and repoint the site copy at it. Keep the flight's `packages/` unmodified.
- **Byte-identical check** for every prototype: build the reference into `/var/tmp/wc-ref` and the prototype into `/var/tmp/wc-proto`, then run `diff -rq /var/tmp/wc-ref/html /var/tmp/wc-proto/html`. Any difference must be explained, or the prototype is rejected.
- The machine has 33 worker threads. Run nothing else heavy while timing.

## What is already measured (settled)

Reference: `2453 page(s), 52.2 MB in 30.2s — typst-compile 30.0s`. Passes, from an `--iterations` run: `5 convergence iteration(s) — iter(1) 14.9s, iter(2) 8.6s, iter(3) 13.7s, iter(4) 7.9s, iter(5) 763ms`. The 5th pass is cheap; passes 1-4 are the cost.

Ruled out as the main cost. Each was measured by removing it from a copy:

| Removed | Build | Passes |
| --- | --- | --- |
| nothing | 30.4s | 5 |
| `body-search: false` on every search modal | 30.4s (no change: the asset index is built by `search/.marrow.typ` regardless) | 5 |
| search marrow's body tokenizing/compression | 29.0s | 5 |
| all of `@rookery/search` (empty marrow, no modals) | 28.8s | 5 |
| every `#window`'s body (title bar kept), incl. minted-page backlink rows | 28.9s, output 52.2 → 48.0 MB | 5 |

So search is about 2s and window bodies about 1.5s, and neither moves the pass count. Moving windows client-side was considered and rejected; do not revisit it. Pagefind can index the whole site's full text in 1.7s outside Typst.

Prior pass-count spikes in `docs/spikes/`. Read each bold Verdict and do not repeat them:
- `minted-page-pass.md`: an earlier 5th pass came from the minted page footer, `_page-href` in the context part together with `window()` backlink rows.
- `precomputed-idea-graph.md`: feeding the idea graph through `sys.inputs` does not reduce passes.
- `data-only-registry.md`, `registry-update-cost.md`, `settings-without-state.md`: no pass reduction.
- `search-index-off-root.md`, `search-corpus-incremental.md`: the search corpus pass, and narrowed rebuilds.
- `per-note-registry.md`, `minted-page-handle.md`.

## Where the time goes (per-pass profile; full report in `docs/spikes/pass-cost-profile.md`)

The profile came from `rheo compile ... --timings` and `python3 -I docs/spikes/pass-cost-profile.py <trace> --top 25`. Facts about the trace you must know:
- It is 8.3 GB for this site, 58.5M events. Write it to `/var/tmp` (disk-backed), never `/tmp`. Analysis takes about 220s and 226 MB.
- It is multi-threaded (33 threads). The script keeps a stack per thread, and shares are of summed self time. Waiting frames inflate `bundle`/`realize` but not the per-line `func call` rows.
- **Package line numbers in the trace are 5 lines below the function's `#let` line.** Subtract 5. Example: trace `pure.typ:761` is `#let _number-footnotes` at 756.

Hot sites, with each anchor checked to give one hit under `packages/core/0.2.2/src` (or `packages/todos/0.2.3/src`):

| Pass (share of wall) | Self share | Site | Anchor |
| --- | --- | --- | --- |
| 1 (31%) | 8.4% | `_footnotes`, collects footnote payloads | `rg -n '#let _footnotes\(node\)' packages/core/0.2.2/src` (pure.typ ~615) |
| 1 | 6.0% | `_outbound`, link targets; recurses via `node.fields()` | `rg -n '#let _outbound\(node\)' packages/core/0.2.2/src` (links.typ ~37) |
| 1 | 6.0% | `_outbound-tag-selectors`, a SECOND full walk of the same bodies, also via `node.fields()` | `rg -n '#let _outbound-tag-selectors' packages/core/0.2.2/src` (links.typ ~102) |
| 1 | 5.8% | `_strip-labelled` | `rg -n '#let _strip-labelled' packages/core/0.2.2/src` (transclusion.typ ~424) |
| 1 | 3.7% | `_field-parts`, used by every walk | `rg -n '#let _field-parts' packages/core/0.2.2/src` (pure.typ ~604) |
| 2 (19%) | 16.9% | `_promote-cites`, run on EVERY body in `notes` citation mode, with all bib keys | `rg -n '#let _promote-cites' packages/core/0.2.2/src` (bib.typ ~281) |
| 2 | 13.0% | `_cite-scan`, under `_own-cited-keys` (2,453 calls) | `rg -n '#let _cite-scan' packages/core/0.2.2/src` (bib.typ ~42) |
| 2, 3, 4 | 6.4%, 16.8%, 12.0% | `_number-footnotes`; 164k calls in pass 3, 99k in pass 4 | `rg -n '#let _number-footnotes' packages/core/0.2.2/src` (pure.typ ~756) |
| 3, 4 | 3.6%, 4.8% (12.9% inclusive) | `ideas()` row-building `.map`; 43 calls, mostly from todos' `todos()` and `todo-graph` | `rg -n '#let ideas\(' packages/core/0.2.2/src` (data.typ ~307); `rg -n '^#let todos\(\)\|^#let todo-graph\(' packages/todos/0.2.3/src` (graph.typ ~30, ~74) |
| 4 (19%) | 24.7% | Typst's `bibliography` element, reached from citations rendered in footnote side notes (`_fn-side` inside `_footnoted-inner`'s HTML `context`, 24% inclusive over 372 calls) | `rg -n '#let _footnoted-inner' packages/core/0.2.2/src` (bib.typ ~377) |
| 4 | 6.6% | `_is-vertebra`: `_rheo-spine-flat().any(..)`, a linear scan of 2,453 handles per call, 695,712 calls | `rg -n '#let _is-vertebra' packages/core/0.2.2/src` (base.typ ~85) |
| 1 | 40.6% inclusive | `#idea`'s registration `context`, one per note (1,605) | in `packages/core/0.2.2/src/idea.typ`, the `#context {` about line 386 |

Mechanisms already identified:
- `_number-footnotes` runs inside `context { let b = _fn-block.get().first(); .. }` in `_footnoted-inner`, with a mint closure capturing `b` and `notes`. That context is re-evaluated each pass, and the whole body walk with it, even though the output depends on `b` only at marker nodes.
- `_footnoted` (`rg -n '#let _footnoted\(body\)' packages/core/0.2.2/src`, bib.typ ~415) calls `_promote-cites(body, _bib-keys())` whenever the mode is `notes`, before `_footnoted-inner` checks `let notes = _footnotes(body)` and returns early on zero. So a citation-free body still pays the citation walk, and then `_footnotes` walks it again.
- `_outbound` and `_outbound-tag-selectors` walk the same body twice. Both descend through every `node.fields()` entry, where the other walks follow only children/body/child plus `_field-parts`.

## Steps

1. Reproduce the reference summary line and `--iterations` line on the harness. If they differ from the above by more than ~10%, say so and use your own numbers throughout.
2. Prototype and measure each of these, one per build, each against the reference (time, pass count, byte-identical check):
   1. `_is-vertebra` as a set lookup: a module-level dictionary of vertebra handles built once from `_rheo-spine-flat()`.
   2. Fuse `_outbound` and `_outbound-tag-selectors` into one walk returning both lists. Then, separately, restrict its descent to children/body/child/`_field-parts`. That restriction must stay byte-identical: if a field it skips carries links, record that and keep `fields()` there.
   3. Hoist `_number-footnotes` out of `context`: walk once outside, with each minted marker carrying its own small `context` that reads `_fn-block` for `b`.
   4. Skip `_promote-cites` for bodies with no citations: gate on the body's cited keys being empty, or a has-citations flag computed at registration.
   5. Citation rendering in side notes: find whether each side note formats citations through its own bibliography/cite machinery, and prototype formatting each key once per build.
   6. `ideas()` repetition in todos: pass rows once, or cache the row set, so `todos()`/`todo-graph` do not rebuild it 43 times.
3. Combine every prototype that is byte-identical and faster, and measure the combination, cold.
4. **Pass count:** with the combination in place, find what still forces 5 convergence passes. Use the trace's per-pass tables to see which `context`/`state`/`counter` sites are re-evaluated in passes 3-5, and bisect them in a copy. Record which construct is responsible, or that none could be isolated.
5. **Rebuilds:** profile one narrowed `rheo watch` rebuild (touch one note's source) on the reference and on the combination. The operator reports ~10s; no profile of a rebuild exists yet. If `rheo watch` cannot be driven non-interactively, say so and skip this step.
6. Write `docs/spikes/waterline-compile.md`: a bold **Verdict** first (where the 30s goes and how much the proven changes save), a table of every build (change, `typst-compile`, `--iterations` line, byte-identical yes/no), each prototype as a fenced diff, the pass-count finding, the rebuild finding, and a ranked list of the changes worth filing, each with its measured saving.
7. Delete `/var/tmp/wc-*` and every trace when done.

## Non-goals

- Do NOT modify anything under the flight's `packages/`; prototypes live in `/var/tmp` copies and in the report's diffs.
- Do NOT touch the original `~/code/waterline`.
- Do NOT revisit search, window bodies, client-side transclusion, or anything the prior spikes ruled out.
- Do NOT file birds; list them in the report.

## VERIFY

1. `rg -n 'Verdict' docs/spikes/waterline-compile.md` prints at least one hit.
2. `rg -n 'byte-identical' docs/spikes/waterline-compile.md` prints at least one hit.
3. `test ! -e /var/tmp/wc-site` succeeds.

Touches: docs/spikes/waterline-compile.md