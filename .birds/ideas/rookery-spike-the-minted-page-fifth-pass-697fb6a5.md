---
id: rookery-spike-the-minted-page-fifth-pass-697fb6a5
short-id: '69'
title: Spike the minted-page fifth pass
priority: 2
labels:
- perf-cold-build
deps: []
closed: true
---
A spike: find which construct inside a minted note page costs a large real site its 5th convergence pass, by bisecting the page's parts on the real build. The deliverable is a written verdict, not a landed change.

Touches: docs/spikes/minted-page-pass.md

## Background (established, do not re-derive)

- That site's cold build converges in 5 passes, Typst's maximum: about 2.5s, 11.7s, 6.7s, 3.0s, 0.3s. Each pass after the first costs seconds.
- New evidence: with core's per-note mint loop disabled, the build converges in **4** passes (17.3s against 24.6s `typst-compile` on the same package). To disable it, change `for (id, rec) in registry.pairs() {` in `core/0.1.1/.marrow.typ` to `for (id, rec) in registry.pairs().slice(0, 0) {`; `rg -n --hidden -F 'for (id, rec) in registry.pairs() {' core/0.1.1/.marrow.typ` shows the mint loop as the LAST hit. Bibliographies, the search index and the todos marrow were each removed in turn and did NOT change the count. So the extra pass comes from something on the minted pages.
- Prior spikes, read their verdicts first:
  - `docs/spikes/precomputed-idea-graph.md` found that handing the whole idea graph in through `sys.inputs` does not move the count off 5. Knowing the note set earlier is NOT the fix.
  - `docs/spikes/data-only-registry.md` suspects any per-note introspection round trip.
  - Both used the 53-note `core/0.1.1/demo/rheo` fixture. This spike uses the real site build, where removing minted pages demonstrably changes the count.
- The minted page is built in `.marrow.typ`'s mint loop as `let page = [ .. ]`, then passed to `rheo-document(`, possibly through the project's `tpl` (`_idea-page-template`). Its parts, in order:
  - `_idea-ligaments(id, rec)`
  - the hidden mode `html.elem("div", ..)`
  - `tag-style`
  - `_head(_permalink-tab(..), <h1 with show ref: hyperlink>)`
  - the dup-warning
  - the page-body div with `_footnoted(flat)` and `_refs-block(_own-cited-keys(..))`
  - the footer: context-part, and backlinks-part (built from `window(..)` relation rows and `page-list` of `_page-href`/`_handle-title` contexts)
  - the `feeds:item` metadata when syndicating
  - `_fn-block.update(0)`, prepended in the `rheo-document` call

## Steps

1. Copy the flight to `/tmp/mpp-pkg`. Run the harness below with `FLIGHT=/tmp/mpp-pkg`. Build BEFORE with `--iterations` and record the iteration line. Add `--iterations` to every build in this spike, because the iteration COUNT is the measurement and it is deterministic. Timings are noisy, but count them as well.
2. Confirm the 4-pass result: apply the `.slice(0, 0)` change, rebuild, record, revert.
3. Bisect the page's parts. Replace one part (or one half of the list) with `[]` per build and record the count, until you find the smallest set whose removal gives 4 passes. Also try bypassing `tpl` (`if tpl == none { page } else { .. }` forced to `page`) and dropping `_fn-block.update(0)`. Expect page errors when a part is missing; a compile that fails outright is a data point too, so record it.
4. If one part is responsible, prototype a variant of it that keeps its output but avoids the dependency. For example, compute in the mint loop what it reads through introspection. Check that the HTML is byte-identical apart from what you removed.
5. Write `docs/spikes/minted-page-pass.md`: a bold **Verdict** first, then a table of every build (what was removed, iteration line verbatim, `typst-compile`), the culprit and why, and any prototype as a fenced diff.

## Harness: building a large consuming site against THIS flight

A large real consuming site normally resolves `@rookery` from a **git ref**, which is a fixed point your flight's edits never reach. So build a scratch copy of such a site (`W=/tmp/rookery-perf-site`) whose `[packages.rookery]` is repointed with rheo's `path =` source at your flight root (the directory that contains `core/` and `search/`), so that the block holds only `path = "<FLIGHT>"`. Do this once, before you edit anything. Symlink any PDFs, EPUBs and MP4s back rather than skipping them, because some pages `read()` them.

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

- Do not modify anything in the flight except the new document.
- Do not retry feeding the idea graph through `sys.inputs`; that was ruled out.
- Do not change rheo or Typst.

## VERIFY

1. `docs/spikes/minted-page-pass.md` exists with a `**Verdict` line.
2. Its table includes the BEFORE (5-pass) and `.slice(0, 0)` (4-pass) rows with their iteration lines verbatim.
3. `cd core/0.1.1 && just test` still exits 0.