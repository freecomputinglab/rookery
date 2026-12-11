---
id: rookery-spike-a-precomputed-idea-graph-14d9e9e6
short-id: '14'
title: Spike a precomputed idea graph
priority: 2
labels:
- perf-precomputed-idea-graph
deps:
- blocked-by:rookery-spike-a-data-only-registry-a4203c57
closed: true
---
Touches: docs/spikes/precomputed-idea-graph.md

## Goal

Find the floor: how few Typst convergence passes a rookery needs if the idea GRAPH (every note's id, title, tags and links, plus which pages link to which notes) arrives as input instead of being collected by rendering. Today `@rookery/core` builds that graph at render time in `_registry` and the page-links beacons, reads it back with `.final()`/`query()`, and mints pages, backlinks and the index from it, which Typst can only settle by re-rendering. If the graph were computed before the compile and handed in through `sys.inputs`, those reads would become plain dictionary lookups. This bird is a SPIKE that measures that ceiling on the package's demo fixture, in `/tmp` copies, with the graph produced by the package itself. It changes nothing in rheo and ships nothing.

## Depends on the data-only registry spike

This bird is blocked by `rookery-spike-a-data-only-registry-a4203c57` ("Spike a data-only registry"), which writes `<flight path>/docs/spikes/data-only-registry.md`. That spike removes note BODIES from the registry and gives each note a queryable body carrier, `#metadata((raw: body))` under the label `rookery-body:<id>`. Bodies are content, and content cannot travel through `sys.inputs`, which only carries strings. So this spike builds on that patch: the graph is data only, and bodies keep coming from the carrier.

Before starting, read that document. **If its verdict is that the body carrier could not be made to work, stop and report that.** This spike has no base to build on.

## Why this matters (do not re-measure)

- A full waterline build takes ~20s, ~93% of it in Typst's convergence loop at its maximum of 5 passes. Under `rheo watch`, the loop is ~94% of a warm rebuild. The rheo watch spike estimated a document that converged in 2 passes would take a cheap rebuild from ~635ms to about its ~200ms floor. Sources: `/home/lox/code/_fcl/rheo/docs/spikes/rookery-compile-profile.md` and `watch-rebuild-latency.md`.
- A plain rheo page converges in 2 passes. That is the floor rheo alone sets, and the target to beat.
- Baseline at filing (2026-09-26), scratch copy of `core/0.1.1/demo/rheo`: `5 convergence iteration(s)`, 67 pages, 481ms.

## Facts checked at filing

- `sys.inputs` values are always strings. rheo passes `--input KEY=VALUE` and rheo.toml `[inputs]` keys through unchanged (`rheo-context` is reserved). There is no file-based input.
- Typst 0.15.1 round-trips a nested dictionary through `json.encode(d)` and `json(bytes(s))` unchanged (checked with `#assert.eq`).
- Registry readers: `rg -c --hidden '_registry\.final\(\)' core/0.1.1` lists 26 reads across `.marrow.typ`, `src/{transclusion,data,pure,permalink,idea,hyperlink,outline,window}.typ` (plus one demo). The minted pages start from `let registry = _registry.final()` in `.marrow.typ` ~L107 (one hit). Page backlinks are built from `let page-backlinks = (:)` in `.marrow.typ` ~L175 (one hit), fed by `#let _page-links(` in `src/outline.typ` ~L117 (one hit), which queries every page's beacon.
- Search with `--hidden`, because `.marrow.typ` is a dotfile.

## Setup

1. `rm -rf /tmp/pig-pkg && cp -r /home/lox/code/_tangled/fcl.ohrg.org/rookery /tmp/pig-pkg`, then apply the diff recorded in `docs/spikes/data-only-registry.md` to `/tmp/pig-pkg/core/0.1.1` by hand or with `patch`. Rebuild the fixture once to confirm it still matches that document's "after" iteration count.
2. `rm -rf /tmp/pig-fx && cp -r /tmp/pig-pkg/core/0.1.1/demo/rheo /tmp/pig-fx`, and change its `[packages.rookery]` line `path = "../../../.."` to `path = "/tmp/pig-pkg"`.

## Steps

1. **Dump the graph from a normal build.** In `/tmp/pig-pkg/core/0.1.1/.marrow.typ`, add one extra minted page, `rookery-graph.html`, whose only content is `raw(json.encode(graph))`. Here `graph` is a dictionary holding, per note id, the record's data fields (`title` as plain text, `label` as plain text, `tags`, `links`, `tag-links`, `origin`, `created` as a string), plus the page-backlinks map. Build the fixture, extract the JSON text from that page, and save it to `/tmp/pig-graph.json`. Leave out anything that is content and cannot be encoded, and list each such field in the document.
2. **Read the graph from input when present.** Add one helper, e.g. `_graph()`, returning `json(bytes(sys.inputs.at("rookery-graph")))` when that key exists and `none` otherwise. Make the registry readers and `_page-links()` use it when it is not `none`, and skip the `_registry.update` write and the page-links beacon in that case. Titles in the graph are plain text, so where a reader needs a title as content, use the text.
3. **Build with the graph supplied:** `rheo compile . --html --iterations --build-dir /tmp/pig-after --input rookery-graph="$(cat /tmp/pig-graph.json)"`. Record the iteration line and diff the HTML against a build without the input (`diff -r`). Differences that only come from plain-text titles or `loc-N` ids are acceptable if you list them. Report any others.
4. **If the count is still above 2**, find what is left by disabling the remaining introspection one kind at a time (bibliography, body carrier queries, footnote numbering), at most four experiments, recording each count.
5. **Write `docs/spikes/precomputed-idea-graph.md` in the project itself**, at `docs/spikes/` inside your flight path (NOT the main checkout `/home/lox/code/_tangled/fcl.ohrg.org/rookery`, and not a `/tmp` copy), in the style of `per-note-registry.md`: a title, a bolded one-line verdict, the conditions, a table of iteration lines (baseline, data-only registry, graph from input, and each step-4 experiment), an unknowns section, and a closing paragraph on what producing the graph without a prior compile would take in rheo (a static scan of `#idea(` calls, or reusing the previous build's graph under `rheo watch`). That paragraph is analysis only.

## Non-goals

- **Do not edit `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/`, `/home/lox/code/_fcl/rheo`, or `/home/lox/code/waterline`.** Code changes happen in `/tmp` only. The only project file written is the spike document, in the flight.
- Do not implement a rheo pre-pass, a static `#idea` scanner, or watch-mode graph reuse. They are what this spike sizes.
- Do not try to pass note bodies through `sys.inputs`.
- Do not run `jj` or `git`.

## If something is not as described

If an anchor misses, widen the search to `/tmp/pig-pkg` with `--hidden`, and if it is still gone, report it. If the JSON is too long for a command-line argument, put it under an `[inputs]` key in `/tmp/pig-fx/rheo.toml` instead and say so in the document.

## VERIFY

1. `rg -n 'convergence iteration' <flight path>/docs/spikes/precomputed-idea-graph.md` shows at least a baseline line and a graph-from-input line.
2. `rg -n -i 'verdict' <flight path>/docs/spikes/precomputed-idea-graph.md` hits near the top.
3. `cd <flight path>/core/0.1.1 && just test` passes, which shows the real package is unchanged.
4. `bd status <this bird's id>` reports `retired` after landing.