---
id: rookery-defer-the-minted-page-s-context-link-8e3c8844
short-id: 8e
title: Defer the minted page's context link
priority: 2
labels:
- perf-cold-build
deps:
- blocked-by:rookery-resolve-refs-without-passing-the-d974a433
closed: true
---
Tries two ways of emitting a minted note page's "Context" footer link that may let waterline converge in 4 passes instead of 5. If one gives byte-identical output in 4 passes it lands; either way the result is recorded in the existing spike report.

Touches: core/0.1.1/.marrow.typ, docs/spikes/minted-page-pass.md

## Background (established, do not re-derive)

`docs/spikes/minted-page-pass.md` (this repo) bisected waterline's 5th convergence pass down to two parts of the minted page's footer, built in `core/0.1.1/.marrow.typ`'s per-note mint loop. Read its table first.
- **`context-part`**: anchor `rg -n --hidden -F 'let context-part = ' core/0.1.1/.marrow.typ`, one hit, ~line 707.
- **The `window(..)` rows of `backlinks-part`**: `parent-rows`, `child-rows`, `note-rows`.

Removing either part gives 4 passes; with both present it is 5.

What we know about `context-part` itself:
- Replacing it with inert text (no `link`) gives 4 passes.
- Deferring only its `_page-href(..)` call into a `context { }` still gives 5.
- Replacing only its `_handle-title(..)` still gives 5.

So the suspect is the `link(context-dest, ..)` ELEMENT itself, emitted eagerly in the page body.

Two facts point at the fix:
- `page-rows` in the same footer ALSO emits `link(..)` elements, and removing them made no difference. They are built INSIDE their own `context { .. }` (`page-list(gated-back-pages.map(handle => context { .. link(href, shown) }))`).
- `_page-href` (`core/0.1.1/src/outline.typ`, anchor `#let _page-href(handle, here: auto)`) always returns a string URL under rheo when `here:` is passed, so the `label(id)` fallback in `context-dest` is not taken on waterline. rheo's `show link` rule (`rheo-link-rule` in rheo's `crates/core/src/typ/rheo.typ`) returns a string-destination link unchanged, so the rule is not the cause.

## Steps

1. Build BEFORE with the harness below, with `--iterations`. Expect `5 convergence iteration(s)`.

2. **Variant A: defer the whole link, mirroring `page-rows`.** Inside `context-part`'s else-branch, keep `section(..)` and `page-list((..,))` as they are, but make the single row a `context { .. }` that computes `context-href` and `context-dest` and returns `link(context-dest, _handle-title(origin, mode: page-titles))`. The values are the same; only WHEN they are evaluated changes. Rebuild AFTER with `--iterations` into `/tmp/rookery-perf-after` and `diff -rq` against BEFORE.
   - If AFTER reports **4** iterations and the diff is empty, keep variant A and go to step 4.
   - Otherwise revert to the original text and continue.

3. **Variant B: emit the anchor directly.** When `context-href != none`, build the row as `html.elem("a", attrs: (href: context-href + "#" + id), _handle-title(origin, mode: page-titles))` instead of `link(..)`, and keep the `link(label(id), ..)` form for the `none` case. Check that `html` is reachable in `.marrow.typ`; it is used elsewhere in the same loop (`html.elem("div", ..)`). Rebuild with `--iterations` and diff the same way.
   - If AFTER reports 4 iterations and the diff is empty, keep variant B.
   - If the diff is non-empty only in how the `<a>` is serialised (attribute order, an extra class), report the exact difference and REVERT. Byte-identical output is required.
   - Otherwise revert.

4. Append a section `## Follow-up: deferring the context link` to the END of `docs/spikes/minted-page-pass.md`, in the same style as the rest of that report. Include one table row per variant tried (what changed, the iteration line verbatim, `typst-compile`, diff result), and a one-paragraph conclusion: which variant landed, or that neither moved the count. If one landed, also add a short code comment above `context-part` saying why the link is built that way: an eagerly emitted link here costs waterline a fifth convergence pass alongside the backlink windows. Follow the repo's CLAUDE.md comment rules: present tense, no bird ids.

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

- Do not touch `backlinks-part`, `window(..)`, `_page-href`, `_handle-title`, or anything outside `context-part`.
- Do not land a variant that changes any output byte or does not reach 4 passes.
- Do not try further variants beyond A and B; record them as ideas in the doc instead.

## VERIFY

1. `cd core/0.1.1 && just test` exits 0.
2. `docs/spikes/minted-page-pass.md` contains the heading `## Follow-up: deferring the context link`, and under it at least one verbatim `convergence iteration(s)` line per variant tried.
3. If a variant was kept: the final AFTER build's `--iterations` line reports 4 iterations, and `diff -rq /tmp/rookery-perf-before/html /tmp/rookery-perf-after/html` prints nothing. If none was kept: `rg -n --hidden -F 'page-list((link(context-dest' core/0.1.1/.marrow.typ` still prints one hit, showing the original code is restored.