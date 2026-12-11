---
id: rookery-build-the-registry-in-one-linear-pass-b6d1102d
short-id: b6
title: Build the registry in one linear pass
priority: 3
labels:
- perf-cold-build
deps:
- blocked-by:rookery-sort-ids-without-passing-the-registry-feb1bee7
closed: true
---
Builds core's note registry in one linear pass. The per-note `_registry.update(..)` fold, which costs O(N²) per convergence pass, becomes one hidden metadata element per note plus a single query-and-loop when the registry is read.

Touches: core/0.1.1/src/idea.typ, core/0.1.1/src/state.typ, core/0.1.1/.marrow.typ, core/0.1.1/demo/pure/backlinks-off.typ, core/0.1.1/demo/pure/ligaments.typ, core/0.1.1/src/data.typ, core/0.1.1/src/window.typ, core/0.1.1/src/outline.typ, core/0.1.1/src/pure.typ, core/0.1.1/src/base.typ

## Why

Every `#idea` registers itself with `_registry.update(r => { .. r.insert(id, rec); r })` (`src/idea.typ`; anchor: `rg -n -F '_registry.update(r => {' core/0.1.1/src`, one hit). Typst folds a state by calling each update closure with the accumulated dictionary. It keeps every intermediate value, so each `r.insert` copies the whole dictionary. Each call is also memoized, which hashes the whole accumulated dictionary. That makes building the registry O(N²) per pass, about 1,180 notes on waterline.

`docs/spikes/registry-update-cost.md` (in this repo) prototyped the replacement below on the full waterline build. It got **byte-identical HTML across 1,783 pages, the same 5 convergence passes**, and a lower `typst-compile`, though that was a single noisy run under load. Read its "The change" and "The risk" sections before starting.

**One correction to the spike's prototype.** It built the dictionary with `query(..).fold((:), (acc, elem) => ..)`. Every fold step is a memoized closure call whose key hashes the growing `acc`, which reintroduces the quadratic hashing. Use a plain `for` loop instead: loop bodies are not memoized, and inserting into a dictionary the loop owns alone does not copy it.

## Steps

1. Build the BEFORE reference with the harness below, with `--iterations` added, before any edit. Save the iteration line.

2. `src/state.typ`: replace `#let _registry = state("rheo-ideas", (:))` (anchor `#let _registry = state(`, one hit) with a zero-argument function `_registry-final()`. Keep the comment banner above it, updated to describe the new mechanism:
   ```typ
   #let _registry-final() = {
     let out = (:)
     for elem in query(<rookery-rec>) {
       let (id, rec) = (elem.value.id, elem.value.rec)
       let existing = out.at(id, default: none)
       if id in out and existing != rec {
         panic(/* the EXACT message string currently in idea.typ's update closure, with
                   `origin` replaced by `rec.origin` */)
       }
       out.insert(id, rec)
     }
     out
   }
   ```
   Copy the panic message verbatim from `idea.typ`'s current closure; the only change is that the second origin is read from `rec.origin`. Insertion order must match the old fold's: `query` returns elements in document order, which is the order state updates were folded in.

3. `src/idea.typ`: replace the whole `_registry.update(r => { .. })` expression, panic included, with `[#metadata((id: id, rec: rec)) <rookery-rec>]`, at the same position in the same block. Do not move it relative to the "Hidden referenceable anchor" block below it.

4. `src/idea.typ`: rewrite the comment that begins `LIGAMENTS does NOT emit from here any more` (anchor; one hit, just below the update). It warns that adding ANY per-note queryable element here broke 5-pass convergence on waterline. It must now say that this spot emits exactly one per-note element, the `<rookery-rec>` registry carrier, which REPLACES the state update rather than adding to it, and that a ligament or any further per-note element must still not be added here, for the reason it records. Per the repo's CLAUDE.md, describe the present only: no "used to", no history.

5. Rename every `_registry.final()` read to `_registry-final()`. As filed, the code reads (`rg -n --hidden '_registry\.final\(\)' core/0.1.1 | rg -v ':\s*//'`) are:
   - `src/state.typ` ×2 (in `_reg-merge` and `_reg-final`)
   - `.marrow.typ` ×1 (`let registry = _registry.final()`)
   - `demo/pure/backlinks-off.typ` ×1
   - `demo/pure/ligaments.typ` ×1 (the assertion comparing `_reg-final()` against it)

   Fix the import lists that name `_registry`: `.marrow.typ` (the long `#import "@rookery/core:0.1.1": _registry, ..` line), `demo/pure/backlinks-off.typ`, `demo/pure/ligaments.typ`. In each, replace `_registry` with `_registry-final`. Do NOT touch `core/0.1.0/`, which is a released version.

6. Sweep the comment mentions so none describes a state that no longer exists. `rg -n --hidden '_registry' core/0.1.1 -g '*.typ' | rg ':\s*//'` lists them as filed:
   - data.typ ×6
   - state.typ ×4 (including the `_registry.update(..)` mention near `_reg-final`)
   - window.typ ×1
   - outline.typ ×2
   - pure.typ ×2
   - base.typ ×1 (the `_registry` line in the module map)
   - idea.typ ×1
   - demo/pure/ligaments.typ ×2

   Reword each to name `_registry-final()` and read correctly: it is now a query plus a loop, memoized per pass, not a state resolution. Where a comment's argument is about the cost of "one state resolution per note", restate it as one `_registry-final()` call per note. Keep these edits minimal.

7. Rebuild AFTER with `--iterations`, diff, and confirm the pass count.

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

- Do not change `_reg-final`/`_reg-merge`'s ligament merge logic, or `_LIG-RECS`.
- Do not add any other per-note element anywhere. `<rookery-rec>` replaces the state update and is the only one.
- Do not touch `core/0.1.0/`, other packages, or waterline.
- Do not keep a `_registry` state "for compatibility". Nothing outside `core/0.1.1` reads it (checked across this repo and waterline at filing time).

## VERIFY

1. `cd core/0.1.1 && just test` exits 0.
2. `typst compile --root core/0.1.1 core/0.1.1/demo/pure/backlinks-off.typ /tmp/regbuild-bo.pdf` exits 0. It is not part of `just test`. If `--root` is wrong for its imports, use the same invocation style `just test` uses for `demo/pure/ligaments.typ` (see `core/0.1.1/Justfile`).
3. `rg -n --hidden '_registry\.(update|final)\(' core/0.1.1` prints nothing.
4. `diff -rq /tmp/rookery-perf-before/html /tmp/rookery-perf-after/html` prints nothing.
5. The AFTER `--iterations` line reports **5 or fewer** convergence iterations. A Typst "did not converge" warning, or 6+, is a FAIL: stop and report it with both iteration lines; do not try to work around it. Report both `typst-compile` figures, and say whether other builds were running at the time.