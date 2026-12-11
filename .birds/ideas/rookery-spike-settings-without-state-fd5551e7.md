---
id: rookery-spike-settings-without-state-fd5551e7
short-id: fd
title: Spike settings without state
priority: 2
labels:
- perf-settings-without-state
deps: []
closed: true
---
Touches: docs/spikes/settings-without-state.md

## Goal

Find out whether `@rookery/core`'s document-wide SETTINGS cost Typst convergence passes. `#show: rookery.with(..)` writes every setting (prefix, idea directory, CSS prefix, window depth, the bibliography, every `display-*` flag, and more) into a Typst `state` with `.update()`, and the rest of the package reads them back with `.final()`. Each `.final()` read of a value that is only settled by the render is a candidate for costing a pass, even though these values never actually change. This bird is a SPIKE. It measures the ceiling, meaning how many passes a document needs if the settings were free, by hard-coding them in a `/tmp` copy. It ships nothing and does not design the real mechanism.

## Why this matters (do not re-measure)

- A full build of waterline's rookery takes ~20s, ~93% of it in Typst's convergence loop, which runs its maximum of 5 passes. One pass fewer is worth roughly 3s cold and a large share of each `rheo watch` rebuild. Source: `/home/lox/code/_fcl/rheo/docs/spikes/rookery-compile-profile.md`.
- Pass counts measured 2026-09-23: plain rheo page = 2; `#show: rookery` with no notes = 3; plus any `#idea` = 4; plus a citation = 5. The 3rd pass comes from `context _page-links-beacon(doc)`, whose context exists to read `_pfx()` (a settings `.final()`) and `state("rheo-handle").get()`. Making that beacon contextless did NOT reduce the count once any note exists. **So the settings may well cost nothing, and this spike exists to confirm or refute that with a number, not to assume it.**
- Baseline at filing (2026-09-26), scratch copy of `core/0.1.1/demo/rheo`: `5 convergence iteration(s) — iter(1) 34ms, iter(2) 31ms, iter(3) 157ms, iter(4) 141ms, iter(5) 13ms`, 67 pages, 481ms.

## Where the code is (verified at filing)

Search at `core/0.1.1` with `--hidden`, because `.marrow.typ` is a dotfile.

1. **The writes.** `rg -n --hidden '_prefix.update\(prefix\)' core/0.1.1`. One hit, `src/template.typ` ~L684, the first line of the settings block in `rookery()`. The block runs to `_display-title.update(display.title)` (~L722, one hit) and a few lines past it (`_page-titles`, `_footnote-mode`).
2. **The prefix reader.** `rg -n --hidden '#let _pfx\(\) = _prefix.final\(\)' core/0.1.1`. One hit, `src/state.typ` ~L36. `_dir()` and `_c()` just below it read `_idea-dir.final()` and `_css-prefix.final()`.
3. **The display readers.** `rg -n --hidden '#let _DISPLAY-STATES = \(' core/0.1.1`. One hit, `src/state.typ` ~L262. It maps each display key to its state, and `_display-final` (a few lines below) resolves `auto` by `.final()`-reading them.
4. **All other readers.** `rg -n --hidden '\.final\(\)' core/0.1.1/src core/0.1.1/.marrow.typ` lists every `.final()` read (about 80). The settings ones are those on the states written in step 1. Leave `_registry.final()`, `_backlinks`-harvested data, and bibliography-key reads that depend on content alone.

## Setup

1. `rm -rf /tmp/sws-pkg && cp -r /home/lox/code/_tangled/fcl.ohrg.org/rookery /tmp/sws-pkg`.
2. `rm -rf /tmp/sws-fx && cp -r /tmp/sws-pkg/core/0.1.1/demo/rheo /tmp/sws-fx`. In `/tmp/sws-fx/rheo.toml`, change the `[packages.rookery]` line `path = "../../../.."` to `path = "/tmp/sws-pkg"`.
3. Baseline: `cd /tmp/sws-fx && rheo compile . --html --iterations --build-dir /tmp/sws-before`. Expect `5 convergence iteration(s)`.

## Steps

1. **Record what the fixture sets.** Read the `rookery.with(` call in `/tmp/sws-fx/content/lib.typ` (find it with `rg -n 'rookery.with' /tmp/sws-fx/content`) and write down each setting's value, taking the default from `rookery()`'s parameter list in `src/template.typ` for anything unset.
2. **Hard-code them** in `/tmp/sws-pkg` only. Make `_pfx()`, `_dir()`, `_c()`, `_display-final` and each other settings reader return the fixture's literal value instead of calling `.final()`, and delete the matching `.update()` lines from the settings block. The result is only correct for this one fixture, and that is the point: it measures the ceiling.
3. **Rebuild** into `/tmp/sws-after` with `--iterations`, record the iteration line, and run `diff -r /tmp/sws-before/html /tmp/sws-after/html`. The output must be identical, apart from `loc-N` ids. If it is not, a hard-coded value is wrong; fix it before trusting the count.
4. **Write `docs/spikes/settings-without-state.md` in the project itself**, at `docs/spikes/` inside your flight path (NOT the main checkout `/home/lox/code/_tangled/fcl.ohrg.org/rookery`, and not a `/tmp` copy), in the style of `per-note-registry.md` there: a title, a bolded one-line verdict, the conditions, before/after iteration lines, and an unknowns section. If the count dropped, the document should name which settings were responsible (bisect by restoring half at a time, at most three rounds) and sketch, without implementing, how a real project could supply them without state, e.g. rheo.toml `[inputs]` read through `sys.inputs`. If the count did not drop, say so plainly. That retires this lead.

## Non-goals

- **Do not edit `/home/lox/code/_tangled/fcl.ohrg.org/rookery/core/` or anything in `/home/lox/code/waterline`.** Code changes happen in `/tmp` only. The only project file written is the spike document, in the flight.
- Do not change the registry, `#idea`, minted pages, or the page-links beacon. Those are other experiments.
- Do not design or implement the replacement mechanism beyond a paragraph in the document.
- Do not run `jj` or `git`.

## If something is not as described

If an anchor above misses, widen the search to `/tmp/sws-pkg` with `--hidden`, and if it is still gone, report which one rather than guessing.

## VERIFY

1. `rg -n 'convergence iteration' <flight path>/docs/spikes/settings-without-state.md` shows a before and an after line.
2. `rg -n -i 'verdict' <flight path>/docs/spikes/settings-without-state.md` hits near the top.
3. `cd <flight path>/core/0.1.1 && just test` passes, which shows the real package is unchanged.
4. `bd status <this bird's id>` reports `retired` after landing.