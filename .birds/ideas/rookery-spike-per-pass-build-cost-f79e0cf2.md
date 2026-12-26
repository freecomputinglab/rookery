---
id: rookery-spike-per-pass-build-cost-f79e0cf2
short-id: f79
title: Spike per-pass build cost
created-at: 2026-12-26T18:13:10+01:00
priority: 3
labels:
- perf-cold-build
deps: []
closed: true
closed-at: 2026-12-26T18:48:14+01:00
---
## Goal

A spike: find WHERE the time goes in a large real site's cold build, by source line and by convergence pass, using Typst's own timing trace. The deliverable is a written report plus the small analysis script that produced it. Change no package code.

Earlier spikes in `docs/spikes/` all counted convergence passes, and all but one found no lever. This one measures cost per pass instead. The 5th pass is now cheap; passes 2-4 are where the seconds are.

## Background (established before filing; do not re-derive)

- **Current numbers** (rheo, a 2,453-page site, `--iterations`): `5 convergence iteration(s) — iter(1) 15.6s, iter(2) 8.7s, iter(3) 13.0s, iter(4) 7.7s, iter(5) 780ms`. Cold `typst-compile` without instrumentation is about 30s. Removing `@rookery/search` entirely saves only about 2s and leaves the count at 5, so search is NOT the main cost. Don't spend time on it.
- **Prior verdicts.** Read the bold Verdict line of each and do not repeat a ruled-out experiment: `docs/spikes/minted-page-pass.md` (the 5th pass came from the minted page's footer: `_page-href` in the context part plus `window()` backlink rows), `precomputed-idea-graph.md`, `data-only-registry.md`, `settings-without-state.md`, `registry-update-cost.md`, `search-index-off-root.md`.
- **The trace.** `rheo compile <dir> --html --timings <out.json>` writes a Chrome trace event file. Verified on core's demo:
  - It is a single-line JSON array of flat objects, e.g. `{"name":"func call","cat":"typst","ph":"B","ts":2014.79,"pid":1,"tid":1,"args":{"file":"@rookery/core:0.2.2\"/src/outline.typ\"","line":18}}`.
  - `ph` is only `B`/`E`, there is one thread, and `ts` is in microseconds.
  - `func call` events carry `file` and `line`. Package files appear as `@rookery/<pkg>:<ver>"/src/<file>.typ"`.
  - Passes are bracketed by events named `iter (1)` … `iter (5)`.
  - Other event names include `realize`, `context`, `state-update`, `state.get`, `metadata`, `html block fragment`, `for loop`.
- **The trace is huge.** Core's tiny demo produced 72 MB and 529k events. The large site will be tens of GB at a guess, so you cannot `json.load` it. Stream it: read fixed-size chunks and match events with a regex such as `\{"name":"((?:[^"\\]|\\.)*)","cat":"[^"]*","ph":"([BE])","ts":([0-9.]+),"pid":\d+,"tid":\d+,"args":(null|\{(?:[^{}"]|"(?:[^"\\]|\\.)*")*\})\}`, carrying the unmatched tail of each chunk into the next. Before any big run, check space with `df -h /var/tmp` and write the trace under `/var/tmp`, not `/tmp` (which may be RAM-backed). If there is under ~40 GB free, stop and report rather than fill the disk.
- **Harness.** The large site is `~/code/waterline/rookery`. It resolves `@rookery` with `[packages.rookery] path = …` in its `rheo.toml`. Copy it and repoint that path at YOUR FLIGHT'S `packages/` directory, so the build reads the flight. Change nothing in the original:
  ```bash
  rsync -a --exclude build ~/code/waterline/rookery/ /var/tmp/ppc-site/
  sed -i 's#^path = .*#path = "<FLIGHT>/packages"#' /var/tmp/ppc-site/rheo.toml
  rheo compile /var/tmp/ppc-site --html --input today=2026-12-26 --build-dir /var/tmp/ppc-build -q
  ```
  Use a plain build (no `--timings`) for the reference wall time, and take `typst-compile` from rheo's summary line. `--timings` and `--iterations` both slow the compile, so never report their wall time as a timing.

## Steps

1. Run the reference build above and record its summary line.
2. Run once with `--timings /var/tmp/ppc-trace.json`.
3. Write `docs/spikes/pass-cost-profile.py` (Python 3, standard library only, run with `python3 -I`). It streams the trace, keeps a B/E stack, and computes, per pass (between the `iter (N)` markers) and overall:
   - (a) inclusive and self time per `(file, line)` for `func call` events;
   - (b) self time per event name;
   - (c) the same as (a), grouped by file.
   It prints the top 25 of each, per pass. Self time is a frame's duration minus its children's.
4. Run it and write `docs/spikes/pass-cost-profile.md`:
   - a bold **Verdict** first: which few source lines or constructs dominate passes 2-4, with their share;
   - the reference summary line;
   - per-pass top tables, trimmed to what matters;
   - for each top site: the line's text and what it does;
   - a short list of concrete follow-up experiments, each one sentence with the expected saving. Don't file them; list them for the operator.
5. Delete `/var/tmp/ppc-trace.json`, `/var/tmp/ppc-site` and `/var/tmp/ppc-build` when done.

## Non-goals

- Do NOT edit anything under `packages/`, and do not edit the original site.
- Do NOT re-run the pass-count bisections the prior spikes did.
- Do NOT commit the trace or any build output.

## VERIFY

1. `python3 -I docs/spikes/pass-cost-profile.py --help` exits 0 (give it an argparse `--help`).
2. `rg -n 'Verdict' docs/spikes/pass-cost-profile.md` prints at least one hit.
3. `test ! -e /var/tmp/ppc-trace.json` succeeds.

Touches: docs/spikes/pass-cost-profile.py, docs/spikes/pass-cost-profile.md