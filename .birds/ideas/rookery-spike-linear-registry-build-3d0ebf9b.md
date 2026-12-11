---
id: rookery-spike-linear-registry-build-3d0ebf9b
short-id: 3d
title: Spike linear registry build
priority: 2
labels:
- perf-cold-build
deps: []
closed: true
---
A spike: measure what folding the note registry through `_registry.update(r => ..)` costs per convergence pass, and test one alternative that builds it in linear time. The deliverable is a written verdict, not a landed change.

Touches: docs/spikes/registry-update-cost.md

## Background (established, do not re-derive)

- Every `#idea` registers itself with `_registry.update(r => { .. r.insert(id, rec); r })`, in `core/0.1.1/src/idea.typ` (anchor: `rg -n -F '_registry.update(r => {' core/0.1.1/src`, one hit, ~line 504, inside the idea constructor). The same closure panics on a duplicate id via `existing != rec` (one hit, a line or two below). `_registry` is `state("rheo-ideas", (:))` in `src/state.typ` (anchor `#let _registry = state(`). It is read through `_registry.final()` in `state.typ` (`_reg-final` and one other helper) and once in `.marrow.typ`.
- Typst folds a state by calling every update closure in document order with the accumulated value (`sequence_impl` in typst-library 0.15's `introspection/state.rs`). It keeps EVERY intermediate value (`stops.push(current.clone())`), so the dictionary each closure receives is shared and `r.insert` copies the whole thing. The call is also memoized, so the memo key hashes the whole accumulated dictionary. Both are O(N) per note, which makes the fold O(N²) per pass. A dictionary caches no hash.
- Measured on waterline (~1,180 notes): this closure was 5,697 calls and 1.1s of CPU across the build, about 0.5s of it serial on the main thread in each of passes 2 and 3. That is the ceiling for what this spike can win.
- Ruled out already, do not retry: splitting the registry into one state per note. `docs/spikes/per-note-registry.md` built it, got byte-identical output, and abandoned it because watch latency got worse. Read its verdict section.
- A hard constraint, recorded in a comment in `idea.typ` (anchor: `rg -n -F 'LIGAMENTS does NOT emit from here' core/0.1.1/src`): adding ANY extra queryable per-note element, even an empty `#metadata`, once tipped waterline over Typst's 5-pass limit ("document did not converge within five attempts"). An alternative must REPLACE the per-note `state.update` element, not add one beside it. `docs/spikes/data-only-registry.md` is related prior art (a per-note metadata body carrier); read its verdict.

## Steps

1. Copy the package to a scratch dir outside the flight: `cp -r <flight> /tmp/regupd-pkg`. Run the harness below with `FLIGHT=/tmp/regupd-pkg`. Build the BEFORE reference with `--iterations` added, and record the iteration line.
2. Prototype in `/tmp/regupd-pkg` (never in the flight): replace the per-note `_registry.update(..)` with ONE element per note that carries `(id: id, rec: rec)`, for example `[#metadata((id: id, rec: rec)) <rookery-rec>]`. Then make `_registry.final()`'s readers build the dictionary with a single `query(<rookery-rec>)` folded in Typst. Keep the duplicate-id panic semantics: an identical re-registration is allowed, a differing one panics with the same message. Every reader that calls `_registry.final()` must get the same dictionary as before. List them with `rg -n '_registry\.(final|get|at)\(' /tmp/regupd-pkg/core/0.1.1` and include `.marrow.typ` (use `rg --hidden`).
3. Build AFTER the same way and `diff -rq` against BEFORE. Record the iteration count and per-pass times. If it fails to converge, or the count rises, stop there: that is a valid verdict, so write it up.
4. Write `docs/spikes/registry-update-cost.md` in the style of the neighbouring spike reports. Lead with a one-paragraph bold **Verdict**. Then cover setup (commands, binary, project), the BEFORE and AFTER iteration lines, the `diff -rq` result, `typst-compile` figures, a caveat that timings came from a shared machine, and the patch as a fenced diff so a follow-up bird can apply it.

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

- Do not modify anything under `core/` in the flight. The flight carries only the new document.
- Do not retry the per-note-state split.
- Do not touch `_ref-text` or `_sort-ids`; they are separate birds.

## VERIFY

1. `docs/spikes/registry-update-cost.md` exists and contains a line starting with `**Verdict`.
2. It quotes both BEFORE and AFTER `convergence iteration(s)` lines verbatim.
3. It states the `diff -rq` outcome (empty, or which files differ and why).
4. `cd core/0.1.1 && just test` still exits 0 (proves the flight's package is untouched).