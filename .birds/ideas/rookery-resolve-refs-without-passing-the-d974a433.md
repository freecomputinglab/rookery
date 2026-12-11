---
id: rookery-resolve-refs-without-passing-the-d974a433
short-id: d9
title: Resolve refs without passing the registry
priority: 4
labels:
- perf-cold-build
deps: []
closed: true
---
Stops every `_ref-text` call from handing the whole note registry to a memoized Typst call, which makes waterline's cold build about 6s faster with byte-identical output.

Touches: core/0.1.1/src/pure.typ, core/0.1.1/src/state.typ, core/0.1.1/src/data.typ, core/0.1.1/src/hyperlink.typ, core/0.1.1/src/transclusion.typ, core/0.1.1/src/permalink.typ, core/0.1.1/src/outline.typ, core/0.1.1/.marrow.typ

## Why

Typst memoizes every closure call. The memo key hashes the closure's arguments, and a closure value is hashed together with everything it captures. A Typst dictionary caches no hash, so hashing one walks every entry. `_ref-text(reg)` takes the WHOLE registry (~1,180 notes on waterline, each record carrying content) as an argument and returns a fresh closure that captures it. So every call costs time proportional to the corpus, and it is called once per minted note per convergence pass from `.marrow.typ`, plus from `ideas()`, `#hyperlink`, windows, permalinks and outlines. A native profile of waterline's cold build put **18.8% of all CPU** in closure memo-key hashing. In the Typst trace, `pure.typ`'s `_ref-text` was the top self-time entry (12.2s of CPU, 8,532 calls, about half of it on the serial main thread).

A prototype of exactly the change below took waterline's `typst-compile` from 40.2s to 34.9s, with iteration times going from 2.7/13.5/9.7/4.3/0.5s to 2.5/11.7/6.7/3.0/0.3s, and `diff -rq` of the full HTML output was empty.

The fix: the resolver reads the registry itself instead of being handed it. Every one of the seven call sites already passes exactly `_reg-final()`: they either call it inline or bind `let reg = _reg-final()` a few lines above. So a module-level closure that calls `_reg-final()` inside its body is semantically identical. It captures nothing large, and its own hash is computed once.

## Steps

1. Run the harness below to build the BEFORE reference (`/tmp/rookery-perf-before`). Do this before touching any file.

2. In `core/0.1.1/src/state.typ`, append a new top-level definition AFTER `_reg-final` (anchor: `rg -n -F '#let _reg-final() = {' core/0.1.1/src`, one hit, `state.typ` ~line 817). `state.typ` already sees `_plain` and `_norm` through `#import "base.typ": *` (base imports `pure.typ`), and the package entrypoint `src/lib.typ` re-exports `state.typ` with `#import "state.typ": *`, so no import changes are needed:

   ```typ
   #let _ref-text-live = it => {
     if it.at("supplement", default: auto) != auto {
       _plain(it.supplement)
     } else {
       let id = str(it.target)
       let rec = _reg-final().at(id, default: none)
       if rec == none { "" } else {
         let l = rec.at("label", default: none)
         if l == none or l == "" { _norm(id) } else { l }
       }
     }
   }
   ```

   Its body is the body of the existing `_ref-text` in `pure.typ` (anchor: `rg -n -F '#let _ref-text(reg) = it => {' core/0.1.1/src`, one hit, ~line 391), with `reg.at(id, ..)` replaced by `_reg-final().at(id, ..)`. Diff the two bodies to confirm nothing else differs. If `_ref-text` has changed since filing, port its CURRENT logic, not the snippet above.

3. Replace each call site. Run `rg -n --hidden '_ref-text\(' core/0.1.1`. As filed it prints these seven code hits, plus three comment mentions in `pure.typ` that you leave alone:
   - `src/data.typ`, in `ideas(`: `let ref-text = _ref-text(reg)` becomes `let ref-text = _ref-text-live`
   - `src/hyperlink.typ`, in `hyperlink(`, twice: `_rec-label(rec, _ref-text(reg))` becomes `_rec-label(rec, _ref-text-live)`
   - `src/transclusion.typ`: `_rec-label(rec, _ref-text(reg))` becomes `_rec-label(rec, _ref-text-live)`
   - `src/permalink.typ`: `_ref-text(_reg-final())` becomes `_ref-text-live`
   - `src/outline.typ`: `let ref-text = _ref-text(_reg-final())` becomes `let ref-text = _ref-text-live`
   - `.marrow.typ` (a hidden file at the package root), in the `title:` block of the per-note `rheo-document(`: `_rec-label(rec, _ref-text(reg))` becomes `_rec-label(rec, _ref-text-live)`

   Before each replacement, check that the `reg` it passes is bound from `_reg-final()` in the same function (`let reg = _reg-final()`). If one is NOT, leave that site on `_ref-text(reg)` and say so in your report. A now-unused `let reg = _reg-final()` may be removed only if nothing else in that block reads `reg`.

4. Add `_ref-text-live` to `.marrow.typ`'s import list (anchor: `rg -n --hidden -F '_ref-text, _rec-label' core/0.1.1/.marrow.typ`, one hit, ~line 92): insert `_ref-text-live, ` right after `_ref-text, `.

5. Keep `_ref-text(reg)` itself in `pure.typ`. The comment-only mentions of it remain, and nothing outside this package should break. If `rg --hidden '_ref-text\(' core/0.1.1` shows no code callers left, you may update `pure.typ`'s banner above `_ref-text` to point at `_ref-text-live` as the resolver to reach for inside a `context`, and why: passing the registry to a memoized call hashes all of it.

6. Rebuild into `/tmp/rookery-perf-after` with the harness and diff.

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

- Do not touch `_sort-ids` or `_registry.update`. They have the same smell and are filed separately.
- Do not change `_reg-final`, `_LIG-RECS` or any ligament code.
- Do not "optimise" `_rec-label`, `_plain-with` or `_body-text-with`.
- Follow this repo's CLAUDE.md comment rules: describe the present, no bird ids, no "used to".

## VERIFY

1. `cd core/0.1.1 && just test` exits 0.
2. `cd search/0.1.1 && just test` exits 0.
3. `rg -n --hidden '_ref-text\(reg\)|_ref-text\(_reg-final' core/0.1.1` prints nothing, unless step 3 found a site legitimately left alone, which your report names.
4. `diff -rq /tmp/rookery-perf-before/html /tmp/rookery-perf-after/html` prints nothing.
5. Report both builds' `typst-compile` figures from rheo's summary line. Expect roughly 5s less; this is informational, not a gate.