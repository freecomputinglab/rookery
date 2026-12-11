---
id: rookery-sort-ids-without-passing-the-registry-feb1bee7
short-id: feb
title: Sort ids without passing the registry
priority: 1
labels:
- perf-cold-build
deps:
- blocked-by:rookery-resolve-refs-without-passing-the-d974a433
closed: true
---
Stops `_sort-ids` from taking the whole note registry as an argument, so a sorted `ideas()` or `#window` no longer hashes the entire corpus on every call.

Touches: core/0.1.1/src/pure.typ, core/0.1.1/src/state.typ, core/0.1.1/src/data.typ, core/0.1.1/src/window.typ

## Why

Typst memoizes every closure call, and the memo key hashes every argument. A Typst dictionary caches no hash, so passing the registry (~1,180 records with content on waterline) costs time proportional to the corpus on every call. That holds even when the function returns at once, as `_sort-ids` does whenever `sort != "date"`. This is the same mechanism a sibling bird fixes for `_ref-text`, where it was measured at about 6s of waterline's cold build. Here the call count is lower (~108 `ideas()` calls per pass, plus sorted windows), so expect well under a second. The saving is UNMEASURED, so measure it and report it.

`_sort-ids(ids, reg, sort)` lives in `core/0.1.1/src/pure.typ` (anchor: `rg -n -F '#let _sort-ids(ids, reg, sort)' core/0.1.1/src`, one hit, ~line 258). It reads `reg` only in its inner `stamp-of` helper, to get each id's `created`. Both callers pass exactly `_reg-final()`:
- `src/data.typ`, in `ideas(`: `let ids = _sort-ids(survivors, reg, sort)` (`reg` is `let reg = _reg-final()` earlier in `ideas`)
- `src/window.typ`, inside the `context {` of `#window`: `_sort-ids(named + tagged, reg, sort)` (`reg` is `let reg = _reg-final()` at the top of that context)

`pure.typ` must stay free of state reads, which is why it takes `reg` today. So the registry-reading variant goes in `state.typ`, beside `_reg-final`.

## Steps

1. Build the BEFORE reference with the harness below, before any edit.
2. In `core/0.1.1/src/state.typ`, after `#let _reg-final() = {` (one hit), add `#let _sort-ids-live(ids, sort)`. Its body is `_sort-ids`'s body verbatim, except that `stamp-of` reads `_reg-final().at(id).at("created", default: none)`. Hoist `let reg = _reg-final()` to the top of the function body only if that function is never passed `reg`. The point is that `reg` must not be an ARGUMENT of any memoized call.
3. Point both callers above at `_sort-ids-live(<ids>, sort)`.
4. Leave `_sort-ids` in `pure.typ` if anything still calls it (`rg -n '_sort-ids\(' core/0.1.1`). If nothing does, delete it and move its banner comment (the "lexicographic"/"date" ordering contract) onto `_sort-ids-live`.
5. Rebuild AFTER and diff.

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

- Do not change the ordering rules: lexicographic by full id; "date" newest first, undated last, ties by ascending id.
- Do not touch `_ref-text`, `_registry.update`, or any other function that receives `reg`. Those are separate birds.
- Do not convert `ideas()`'s own `.map(id => ..)` closures. A closure passed to `array.map` is hashed once, not per element.

## VERIFY

1. `cd core/0.1.1 && just test` exits 0.
2. `rg -n '_sort-ids\(\S*, reg' core/0.1.1/src` prints nothing.
3. `diff -rq /tmp/rookery-perf-before/html /tmp/rookery-perf-after/html` prints nothing.
4. Report both `typst-compile` figures; informational only.