---
id: rookery-spike-search-index-off-the-root-599daa0d
short-id: '59'
title: Spike search index off the root
priority: 3
labels:
- perf-cold-build
deps: []
closed: true
---
A spike: decide how `@rookery/search` should build its search index without spending ~3s of a cold build on the serial bundle root, and prototype the chosen route. The deliverable is a written verdict plus a patch, not a landed change.

Touches: docs/spikes/search-index-off-root.md

## Background (established, do not re-derive)

- `search/0.1.1/.marrow.typ` (a hidden file) is one root-level `#context {` block. It runs `let rows = ideas().filter(e => e.page != none)`, tokenises every body (`_cached-tokens`), and ranks terms with `_compress-ranked(toks, body-terms: .., df-ceiling: ..)`, defined in `search/0.1.1/src/compress.typ` (anchors `#let _compress-ranked(` and `#let _cached-tokens(body, hits) = {`, one hit each). It then attaches ligaments per row, updates `_corpus-cache`/`_rows-cache`, and emits `asset(_index-asset-path, json.encode(final-rows, ..))`. Find these with `rg -n --hidden 'let rows = ideas|_compress-ranked\(|asset\(_index-asset-path' search/0.1.1`.
- Typst evaluates bundle-root content on ONE thread, before the 1,783 documents are laid out in parallel across 12 workers. On waterline this block ran in convergence pass 2 only (later passes were memo hits), as part of a ~7.7s fully serial stretch.
- Measured on waterline with hyperfine (n=4, cold, no instrumentation): with this file emptied, the cold build went from 29.4s ± 0.2 to 26.3s ± 0.4. The only output difference was the missing `rookery/search/index.json`. No page reads `_corpus-cache`/`_rows-cache` on waterline, though other consumers may (check with `rg -n '_corpus-cache|_rows-cache' search/0.1.1 todos`). About 3s is the prize. A traced run attributed ~4.4s to it, but tracing roughly doubles script-heavy costs.
- `search/0.1.1/Justfile` has `parity` (`node test/parity.mjs`), which pins the Typst ranking rule to the JS one (`src/score.js`, `src/text.js`). Any route must keep `just parity` meaningful, or replace what it guards.
- rheo's own CLAUDE.md says derived artifacts (search indexes included) belong in Typst via `.marrow.typ`, not in a rheo format plugin. Moving the computation into rheo's Rust is therefore out unless the write-up argues for it explicitly.

## Candidate routes to evaluate

A. A Typst WASM plugin (`plugin(..)`) doing tokenising + TF-IDF natively. Still serial, but likely 10-100× faster than Typst script. Costs a build step and a binary in the package.
B. Ship plain-text bodies in `index.json` and compute the ranked terms in the browser, in `search.js`, at load. Removes the Typst cost entirely. Costs index size and first-search latency.
C. A cheaper Typst pass: profile `_compress-ranked`/`_cached-tokens` and remove avoidable work, for example per-term closures in a sort key (`.sorted(key: t => ..)` is called ~1.26M times on waterline).

## Steps

1. Copy the flight to `/tmp/srch-pkg`. Run the harness below with `FLIGHT=/tmp/srch-pkg` and build BEFORE.
2. Measure the split inside the block: rebuild once with `_compress-ranked` stubbed to return `rows.map(_ => "")` and once with the whole block emptied, using `typst-compile` from rheo's summary line, n≥2 each. Report how much is `ideas()`, how much is tokenising, and how much is ranking.
3. Pick the route the numbers favour and prototype it in `/tmp/srch-pkg`. Show that `index.json` is equivalent (route B: the browser-side rows match the old file's `body` terms for a sample of ids) and that every other HTML file is byte-identical.
4. Write `docs/spikes/search-index-off-root.md`: a bold **Verdict** first, then the measurements, the route chosen and why the others lost, its effect on `just parity`, and the prototype as a fenced diff.

## Harness: building waterline against THIS flight

Waterline (`/home/lox/code/waterline/rookery/rheo.toml`) normally resolves `@rookery` from a **git ref** (`[packages.rookery] repo = "/home/lox/code/_tangled/fcl.ohrg.org/rookery"`, `branch = "dev"`), which is a fixed point your flight's edits never reach. So build a scratch copy of waterline's content whose `[packages.rookery]` is repointed with rheo's `path =` source at your flight root (the directory that contains `core/` and `search/`). Run this once, before you edit anything, with `FLIGHT` set to your flight path:

```bash
FLIGHT=/absolute/path/to/your/flight
W=/tmp/rookery-perf-wl
rm -rf "$W" && mkdir -p "$W"
rsync -a --exclude build --exclude '*.pdf' --exclude '*.epub' --exclude '*.mp4' /home/lox/code/waterline/rookery/ "$W/"
(cd /home/lox/code/waterline/rookery && find . -path ./build -prune -o -type f \( -name '*.pdf' -o -name '*.epub' -o -name '*.mp4' \) -print) \
  | while read -r f; do mkdir -p "$W/$(dirname "$f")"; ln -sf "/home/lox/code/waterline/rookery/$f" "$W/$f"; done
perl -0pi -e "s|\[packages.rookery\]\nrepo = \"[^\"]*\"\nbranch = \"[^\"]*\"|[packages.rookery]\npath = \"$FLIGHT\"|" "$W/rheo.toml"
grep -A1 '^\[packages.rookery\]' "$W/rheo.toml"
```

The last line must print `path = "<your FLIGHT>"`. If it still shows `repo =`/`branch =`, the block's shape changed: edit `$W/rheo.toml` by hand so `[packages.rookery]` holds only `path = "<FLIGHT>"`. The PDFs are symlinked rather than skipped because some pages `read()` them.

Build into a directory OUTSIDE the flight (each build is a cold build, ~30-40s; `rheo` on PATH is 0.6.4 and supports `path =`):

```bash
/run/current-system/sw/bin/time -f "wall %es" rheo compile "$W" --html --input today=2026-10-15 --build-dir /tmp/rookery-perf-before -q
```

Do this BEFORE your first edit (the reference), then again after your change into `/tmp/rookery-perf-after`, and compare:

```bash
diff -rq /tmp/rookery-perf-before/html /tmp/rookery-perf-after/html
```

Add `--iterations` to either compile to get the per-pass times on stderr (`5 convergence iteration(s) — iter(1) …`). That flag adds ~20s AFTER the compile while it scans its trace, so never use an `--iterations` run's wall time as a timing; use rheo's own summary line (`typst-compile Ns`) or a run without the flag. The machine is often shared with other agents: wall times swing by several seconds, so report timings but never gate on them.

## Non-goals

- Do not modify `search/` or `core/` in the flight. It carries only the document.
- Do not change ranking semantics (48 body terms, 40% document-frequency ceiling) unless the write-up flags it as a separate decision.
- Do not touch ligaments or narrowed-rebuild behaviour beyond keeping it working.

## VERIFY

1. `docs/spikes/search-index-off-root.md` exists with a `**Verdict` line.
2. It reports at least two `typst-compile` figures per configuration from step 2.
3. It states the `diff -rq` outcome for the prototype.
4. `cd search/0.1.1 && just test` still exits 0.