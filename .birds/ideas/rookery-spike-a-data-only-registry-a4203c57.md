---
id: rookery-spike-a-data-only-registry-a4203c57
short-id: a4
title: Spike a data-only registry
priority: 3
labels:
- perf-registry-data-only
deps: []
closed: true
---
Touches: docs/spikes/data-only-registry.md

## Goal

Find out whether `@rookery/core` needs fewer Typst convergence passes if the note registry stops carrying note BODIES. Today every `#idea` stores its content twice in `_registry` (`raw: body` and `body: _flatten(body)`), and minted note pages and `#window` unfurls re-render those stored copies. The theory is that this "copy of a copy" is what makes a document with any `#idea` need a 4th pass. This bird is a SPIKE. It changes code only in `/tmp` copies, measures the pass count before and after, and writes one decision record. It does not ship anything.

## Why this matters (the numbers, do not re-measure)

- A full build of waterline's rookery (965 pages) takes ~20s, and ~93% of that is Typst's convergence loop, which runs its maximum of 5 passes. Two middle passes are ~76% of it. One pass fewer would be worth roughly 3s cold, and a large share of every `rheo watch` rebuild too (on a warm rebuild the loop is ~94% of the compile). Source: `/home/lox/code/_fcl/rheo/docs/spikes/rookery-compile-profile.md` and `watch-rebuild-latency.md`.
- Pass counts measured 2026-09-23 on minimal projects: plain rheo page = 2; `#show: rookery` with no notes = 3; plus any one `#idea` = 4; plus one citation = 5. Removing every bibliography from waterline still leaves it at 5. Content volume does not change the count. The 3rd pass is `context _page-links-beacon(doc)`, and removing it buys nothing once a note exists. **Nobody has explained the 4th pass. That is what this spike tests.**
- Measured at filing (2026-09-26) on a scratch copy of `core/0.1.1/demo/rheo`: `5 convergence iteration(s) — iter(1) 34ms, iter(2) 31ms, iter(3) 157ms, iter(4) 141ms, iter(5) 13ms`, 67 pages, 481ms.

## Where the code is (verified at filing)

Scope every search at `core/0.1.1` and pass `--hidden`, because `.marrow.typ` is a dotfile and `rg` skips it otherwise.

1. **The record.** `rg -n --hidden 'raw: body,' core/0.1.1`. One hit, `src/idea.typ` ~L461, inside `let rec = (` in `#idea`. The record holds `title, label, raw, body, created, origin, links, tag-links, tags, display`. It is built inside a `context {` block that opens ~L345, and none of `origin`, `created` or `links` reads `.final()`/`query()`.
2. **The write.** `rg -n --hidden '_registry.update\(r =>' core/0.1.1`. One hit, `src/idea.typ` ~L478. It inserts `rec` under `id` and panics on a colliding id whose record differs.
3. **The anchor.** `rg -n --hidden 'kind: "rheo-idea-anchor", supplement: none' core/0.1.1`. One hit, `src/idea.typ` ~L502: `[#figure([], kind: "rheo-idea-anchor", supplement: none)#label(id)]`. **It is EMPTY. It carries no body**, so it cannot simply be queried for one.
4. **The body readers**, the only places a record's `raw`/`body` is used:
   - `rg -n --hidden '#let _body-at\(rec, depth: auto\)' core/0.1.1`. One hit, `src/transclusion.typ` ~L550: `if d <= 1 { rec.body } else { _flatten(rec.raw, depth: d) }`.
   - `rg -n --hidden 'let inner = if depth == 2 \{ rec.body \}' core/0.1.1`. One hit, `src/transclusion.typ` ~L509, the inline marker expansion, which falls back to `_flatten(rec.raw, depth: depth - 1)`.
   - `rg -n --hidden 'let flat = _body-at\(rec, depth: minted-depth\)' core/0.1.1`. One hit, `.marrow.typ` ~L250, the minted note page.
   - `rg -n --hidden 'let body = _body-at\(rec, depth: unfurl\)' core/0.1.1`. Two hits, `src/window.typ` ~L417 (`#window`'s unfurl branch) and ~L543 (`#idea-body`).
   - `ideas()` in `src/data.typ` does NOT read `body`/`raw`. Leave it alone.
5. **The one test fixture shaped like a record** is `raw: [Write #ref(<idea:doshi-velez-finale>) post],` in `core/0.1.1/test/units.typ` ~L184, used by `_rec-label`. Package tests run with `just test` from `core/0.1.1/`. A passing compile is the pass signal.

## Setup

1. Copy the package: `rm -rf /tmp/dor-pkg && cp -r /home/lox/code/_tangled/fcl.ohrg.org/rookery /tmp/dor-pkg`.
2. Copy the fixture: `rm -rf /tmp/dor-fx && cp -r /tmp/dor-pkg/core/0.1.1/demo/rheo /tmp/dor-fx`. In `/tmp/dor-fx/rheo.toml`, the `[packages.rookery]` table reads `path = "../../../.."`. Change it to `path = "/tmp/dor-pkg"`.
3. Check the baseline: `cd /tmp/dor-fx && rheo compile . --html --iterations --build-dir /tmp/dor-fx-before`. The INFO line should read `5 convergence iteration(s)`. `rheo` is on PATH (0.6.4) and has `--iterations`. Keep `/tmp/dor-fx-before` to diff against later.

## Steps

1. **Give each note a queryable body carrier.** In `/tmp/dor-pkg/core/0.1.1/src/idea.typ`, next to the hidden anchor, emit the body as metadata under a label derived from the id, e.g. `[#metadata((raw: body)) #label("rookery-body:" + id)]`, hidden the same way the anchor is. Keep the anchor as it is.
2. **Drop the content from the record.** Remove `raw:` and `body:` from `let rec = (`. Keep every other field.
3. **Point the readers at the carrier.** In `_body-at` and the inline expansion in `src/transclusion.typ`, look the body up with `query(label("rookery-body:" + id)).first().value.raw` and flatten it there (`_flatten(raw)` for depth ≤ 1, `_flatten(raw, depth: d)` otherwise). If a reader only has `rec` and not the id, pass the id through. Every caller is already inside `context`.
4. **Build the fixture again** into a fresh directory: `rheo compile . --html --iterations --build-dir /tmp/dor-fx-after`. Record the iteration line. Then check the output is unchanged: `diff -r /tmp/dor-fx-before/html /tmp/dor-fx-after/html`. Differences only in `loc-N` ids are acceptable if the rest is identical. Report anything else. A spike that changes output has not measured the same document.
5. **Run the package tests** in the copy: `cd /tmp/dor-pkg/core/0.1.1 && just test`. If `units.typ`'s `raw:` fixture breaks, adjust it in the copy and note it.
6. **Only if the fixture drops below 5 passes**, measure waterline too. `cp -r /home/lox/code/waterline/rookery /tmp/dor-wl`. In `/tmp/dor-wl/rheo.toml`, the `[packages.rookery]` table has `repo = "/home/lox/code/_tangled/fcl.ohrg.org/rookery"` and `branch = "dev"`. Replace both lines with `path = "/tmp/dor-pkg"`, because a git ref reads only committed code, never the copy. Build with `rheo compile /tmp/dor-wl --html --iterations --input today=2026-09-26`, once against the unmodified package and once against the patched one, and record passes and wall time for each.
7. **Write `docs/spikes/data-only-registry.md` in the project itself**, at `docs/spikes/` inside your flight path (NOT the main checkout `/home/lox/code/_tangled/fcl.ohrg.org/rookery`, and not a `/tmp` copy), beside `per-note-registry.md`, and in its style: a title, a bolded one-line verdict, the conditions, before/after tables of iteration lines and wall time, and an explicit "unknowns" section. Include the patch as a fenced diff in the document, not as a separate file. If the count did not move, say so plainly. That is a real result, and it would point the 4th pass somewhere other than body storage.

## Non-goals

- **Do not edit `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/` or anything in `/home/lox/code/waterline`.** All code changes happen in `/tmp` copies. The only project file written is the spike document, in the flight.
- Do not touch `ideas()`/`src/data.typ`, the settings `.update()` block in `src/template.typ`, or the page-links beacon. Those belong to other birds or are already ruled out.
- Do not attempt the `sys.inputs` graph idea. It is filed separately and depends on this result.
- Do not run `jj` or `git`.

## If something is not as described

If an anchor above does not hit, widen the search to `/tmp/dor-pkg` with `--hidden`. If it still misses, stop and report which one. If `query()` of a `metadata` label turns out to be unavailable inside one of the readers (for example a context that forbids it), write that down as the finding rather than working around it with a different state.

## VERIFY

1. `rg -n 'convergence iteration' <flight path>/docs/spikes/data-only-registry.md` shows both a before and an after iteration line.
2. `rg -n -i 'verdict' <flight path>/docs/spikes/data-only-registry.md` hits in the opening lines.
3. `cd <flight path>/core/0.1.1 && just test` still passes, which shows the real package was not changed.
4. `bd status <this bird's id>` reports `retired` after landing.