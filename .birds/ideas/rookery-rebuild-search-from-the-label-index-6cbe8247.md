---
id: rookery-rebuild-search-from-the-label-index-6cbe8247
short-id: 6c
title: Rebuild search from ligaments
priority: 3
labels:
- incremental-compile
deps:
- blocked-by:rookery-read-ideas-from-the-label-index-9eb06881
closed: true
---

## Measured since filing (2026-10-07)

With rheo's narrowed rebuilds and both rookery ligament landings in place, a narrowed rebuild of waterline took about 27s for a prose edit inside an idea, and about 13s for an edit to `index.typ` outside any idea. Before the read side landed, the same path took 0.66s. Search is one suspect among several. The waterline spike `wl-profile-a-narrowed-rebuild-6a85e735` ablates it directly, writing up at `/home/lox/code/_fcl/rheo/docs/spikes/narrowed-rebuild-profile.md`. If that write-up exists, use its no-search measurement in step 1 instead of the 92–95ms estimate.
## Rebuild search from ligaments

`@rookery/search`'s `.marrow.typ` (anchor `rg --hidden --no-ignore -n 'let rows = ideas\(\).filter' search/0.1.1/.marrow.typ`, one hit, line 37) builds `rookery/search/index.json` — the WHOLE search index — exactly ONCE per build, at the bundle root, from `ideas()` (`@rookery/core`'s whole-registry reader; every note's finished `body` is in this walk). It also fills `_rows-cache`/`_corpus-cache` (two more module-level caches in `search/0.1.1/src/corpus.typ`) for `#search-index(mode: "inline")`, the `file://` fallback that carries the index inside each page instead of fetching it.

**Waterline uses asset mode, not inline.** `/home/lox/code/waterline/rookery/_lib/template.typ` line 1489 calls `#search-modal(placeholder: "Search the rookery", limit: none)` with no `mode:` override, and `search-modal`'s own default (`search/0.1.1/src/ui.typ`, anchor `rg --hidden --no-ignore -n 'mode: "asset",' search/0.1.1/src/ui.typ`, two hits — `search-bar`'s default at one, `search-modal`'s at the other, both `"asset"`) is `mode: "asset"`. So waterline's build runs the `asset(_index-asset-path, ...)` branch of `.marrow.typ` (line 107) on every build, not the `_rows-cache` branch.

This bird depends on `rookery-read-ideas-from-the-label-index-9eb06881` ("Read ideas from ligaments", this repository) landing first: this bird's whole design assumes `ideas()` already returns the MERGED set (notes evaluated this compile plus notes reconstructed from ligaments) on a narrowed compile — that is that bird's job, not this one's.

Touches: search/0.1.1/.marrow.typ, core/0.1.1/src/data.typ (to expose each row's owning vertebra — see "A gap this bird must close" below). Possibly search/0.1.1/src/corpus.typ if `_compress-corpus`'s signature needs to change to accept a partial batch — confirm by reading it before deciding.

## The problem this bird exists to fix

rheo's single-vertebra narrowed compile (sibling rheo-side bird `rh-single-vertebra-compile-under-watch-f98d0b40`) still splices every package's `.marrow.typ` into EVERY compile, narrowed or not (that bird's own spec: "mould: render a bundle containing a chosen SUBSET of vertebrae, marrow still spliced"). Combined with the sibling read bird's merge (`ideas()` always returns every note, live-evaluated or ligament-reconstructed), this means `.marrow.typ`'s `#context` block at line 10 of this file still walks the FULL corpus and recompresses every note's body on every single-vertebra edit — exactly the floor this bird exists to lower. Left unfixed, this is the search package's unconditional tax on top of whatever the narrowed-compile machinery saves everywhere else: no matter how small the vertebra recompile gets, the search marrow's cost does not shrink with it.

## Step 1: MEASURE FIRST — do not build anything until this step is done

**If search's cost is a small fraction of what a narrowed compile is trying to save, this bird should stop at a report, not build a cache.** Measure before designing anything further.

Harness (same shape as waterline bird `wl-spike-passing-minted-pages-their-handle-57e3c165`, `/home/lox/code/waterline/.birds/ideas/`, which this bird's harness restates since that bird's own instructions forbid editing rookery or waterline source and require every experiment to run against a throwaway copy under `/tmp`):

Waterline pins `@rookery` as a git ref (`[packages.rookery] repo = "/home/lox/code/_tangled/fcl.ohrg.org/rookery"`, `branch = "dev"`, in `/home/lox/code/waterline/rookery/rheo.toml`), so an edited copy is only picked up through a custom config using `path =`:

```bash
W=/tmp/search-marrow-spike; mkdir -p $W
rsync -a --exclude .jj --exclude .git --exclude node_modules --exclude .birds /home/lox/code/_tangled/fcl.ohrg.org/rookery/ $W/base/
sed "s|^repo = \"/home/lox/code/_tangled/fcl.ohrg.org/rookery\"|path = \"$W/base\"|; /^\[packages.rookery\]/,/^\[/{/^branch = \"dev\"/d}" \
  /home/lox/code/waterline/rookery/rheo.toml > $W/base.toml
cd /home/lox/code/waterline && time rheo compile rookery --config $W/base.toml --html --input today=2026-09-27 --iterations --build-dir $W/b-base 2>&1 | tail -20
```

The `INFO @rookery resolves from … (a directory on disk)` line confirms the copy is in use. Never run this against `/home/lox/code/waterline/rookery/build` — always `--build-dir` into `/tmp`, and never kill or signal a `rheo watch` process you did not start, since the operator often has one running. Delete each `$W/b-*` directory once you've read its result (each is sizeable on a 1767-page build).

1. **Baseline.** Run the harness unmodified; record wall time and the `N convergence iteration(s)` line.
2. **Search-emptied variant.** Copy `$W/base` to `$W/no-search`, replace the body of the `#context { ... }` block in `search/0.1.1/.marrow.typ` (lines 10–122, from `let rows = ideas().filter(e => e.page != none)` through the closing brace) with nothing — so the block runs, reads nothing, writes nothing. Confirm the build still produces output (waterline's `#search-modal` calls will render with no index; that is fine for this measurement, this copy is never published). Run the same harness against `$W/no-search`, same `--input`, into `$W/b-no-search`.
3. **Compute search's share.** `search-cost ≈ time(base) - time(no-search)`. A real single-vertebra narrowed compile does not exist yet to measure against directly (its sibling bird has not landed), so use the prior-art figure the narrowed-compile bird itself cites — 92–95ms for a narrowed one-vertebra compile, measured by a waterline spike against this same rookery checkout (see `rh-single-vertebra-compile-under-watch-f98d0b40`'s own bird text) — as the denominator, and say so plainly: this is an estimate against a DIFFERENT measurement's baseline, not a same-harness comparison, because the thing being estimated does not exist yet. If `search-cost / 95ms` is comfortably under about 1/20 (~5%), STOP here: write up both numbers, state that building a cache is not justified by this measurement, and do not proceed to the design below. If it is anywhere near or above that threshold — which is the expected outcome, since the recon below measured the CURRENT full-corpus search build alone at 29.5s/43MB on a 320-note site, several orders of magnitude over a 95ms budget — proceed to the design.
4. Report the two wall-clock numbers and the resulting ratio in your bank message regardless of which branch you took.

## A gap this bird must close: no note currently carries its own owning-vertebra handle on an `ideas()` row

Every registry record DOES carry this internally — `origin` (the owning vertebra's handle string, or `none` outside a rheo compile), set in `core/0.1.1/src/idea.typ` at `let origin = if type(resolved-handle) == str { resolved-handle } else { none }` (anchor `rg --hidden --no-ignore -n 'let origin = if type' core/0.1.1/src/idea.typ`, one hit, line 405) and stored in the registry record at `origin: origin,` (anchor `rg --hidden --no-ignore -n 'origin: origin,' core/0.1.1/src/idea.typ`, one hit, line 464). But the PUBLIC `ideas()` row (`core/0.1.1/src/data.typ`, anchor `rg --hidden --no-ignore -n '#let ideas\(tagged: none' core/0.1.1/src/data.typ`, one hit, line 278) does not expose it — its row literal carries `id`, `name`, `title`, `text`, `label`, `tags`, `body`, `href`, `page`, `created`, and the `index:`/`values:` extras, but no `origin`. `search/0.1.1/.marrow.typ` imports ONLY the public `ideas` symbol (`#import "@rookery/core:0.1.1": (ideas)`) — it has no route to the internal registry or `origin` short of this bird adding one.

Add a plain `origin: rec.at("origin", default: none)` field to the row literal `ideas()` builds (`core/0.1.1/src/data.typ`, same row literal `ideas()` constructs per id — the `tags:`/`body:`/`href:` fields sit beside where this goes). This is a small, unconditional addition (every row gets it, no new tier, no behavior change for an existing caller that does not read the new field) — do not gate it behind `values:` or any other flag.

## Design, once Step 1 justifies it

1. **Attach `search-row:<id>` per note, attributed to its owning vertebra.** In the `.marrow.typ` `#context` block, for each row `ideas()` returns, emit the ligament attach shape with `page: row.origin` (the field this bird just added) and `value:` the row's OWN finished entry exactly as `final-rows` builds it today (`id`, `name`, `text`, `tags` when non-empty, `body` (the compressed term vector for that note), `created` when dated, `href`). This package cannot import rheo's convenience helpers either (the same constraint the sibling emit bird documented) — confirm the landed raw `#metadata(..)<rheo-ligament:attach>` shape before writing, or use whatever small private helper the sibling emit bird already added to `@rookery/core`, if it is reachable from here. A note with `origin == none` (no rheo compile, or a marrow-minted artifact with no owning vertebra — should not happen for a real note, but guard it) is skipped with a comment, same as the rest of this package degrades gracefully off-rheo.
2. **On a narrowed compile, reuse cached rows for notes not evaluated this round, recompute only the rest.** `rheo-ligament-get` not being `none` is the signal (same check the sibling read bird's `_ligaments()` uses — reuse that function or its equivalent rather than re-deriving the check). Partition `ideas()`'s rows into EVALUATED (the vertebra that produced this row's data ran this compile) and MERGED-FROM-LIGAMENTS (the sibling read bird reconstructed it) — **state plainly in your bank message how you determined this partition**, since neither `ideas()`'s row nor the sibling read bird's merge currently exposes which case a given id is: the read bird's `_reg-final()` returns one uniform dict with no provenance flag. The straightforward fix, if no cheaper signal exists: ask the sibling read bird (by its landed code, read-only) whether `_ligaments()`/`_reg-final()` could cheaply expose "was this id reconstructed from ligaments" per id (e.g. a parallel set of merged-in ids `_reg-final()` could optionally return alongside the dict) — if that is not already there and adding it to a DIFFERENT, already-landed bird is out of scope for this one, fall back to the always-correct but less optimal rule: recompute a note's row whenever its `idea-body:<id>` or `idea:<id>` value is absent from a PREVIOUS run's cached `search-row:<id>` for that id, or has changed — i.e., compare against what this file itself cached last time, not against a provenance flag the registry doesn't have. Report which approach you used.
3. **Recompute `_compress-corpus`'s term weights only for the notes being recomputed, not the whole corpus — but check this is actually valid before relying on it.** `_compress-corpus` (`search/0.1.1/src/corpus.typ`) takes `body-terms:`/`df-ceiling:` and is called ONCE, batched, over every row's body (`core/0.1.1/.marrow.typ` — sorry, `search/0.1.1/.marrow.typ` line ~55, `_compress-corpus(rows.map(e => e.body), body-terms:, df-ceiling:)`). Read its implementation before assuming a per-note call is equivalent: if its term weights depend on cross-document statistics (document frequency, `df-ceiling` is exactly this), then a cached per-note term vector computed against an OLDER corpus snapshot is stale the moment ANY other note's body changes, even one this compile did not touch — state this plainly as an open uncertainty if you find it, rather than asserting the cache is exact. The pragmatic fallback, if full recomputation turns out to be unavoidable for correctness: cache and reuse everything else (the row's `id`/`name`/`text`/`tags`/`created`/`href`, which are cheap), and recompute ONLY the compressed `body` term vector for every row every time — still potentially a large win if the uncompressed parts of row-building (not term compression) turn out to be where Step 1's measured cost actually sits; re-measure with `--timings` if this distinction turns out to matter and Step 1's number alone does not make it clear which part is expensive.
4. **Write the whole asset every compile, same as today** (`asset(_index-asset-path, json.encode(final-rows, pretty: false))`, unchanged location and shape) — only the per-row COMPUTATION is split between "reused from `search-row:<id>`" and "freshly computed", not the publish step. A narrowed compile still produces one complete `index.json`, identical in shape to today's, just cheaper to assemble.
5. **`_rows-cache`/`_corpus-cache` (the inline-mode path) are out of scope for this bird** unless Step 1's measurement or step 3's investigation finds the asset path alone does not explain the cost — waterline uses asset mode exclusively (see above), so there is no evidence inline mode needs the same treatment yet; note this explicitly as deferred rather than silently skipped.

## Non-goals

- Do not implement anything until Step 1's measurement is done and, if it stops there, do not go past the write-up.
- Do not change `#search-index`/`#search-bar`/`#search-modal`'s public signatures or defaults.
- Do not touch `_rows-cache`/`_corpus-cache` (decision 5) without first showing the asset-mode fix alone is insufficient.
- Do not implement anything in rheo or in the sibling rookery birds (K1/K2) — read their landed code, do not edit it.
- Do not invent a provenance field on a bird you are not implementing (the sibling read bird) — if that is genuinely the cleanest fix, say so in your bank message and use the fallback in design decision 2 instead, or ask rather than editing that bird's already-landed code.

## VERIFY

1. Step 1's measurement is recorded in your bank message with both wall-clock numbers and the resulting ratio, regardless of which branch was taken.
2. If Step 1 stopped the bird: `rg --hidden --no-ignore -n 'search-row:' search/0.1.1/.marrow.typ` prints NOTHING (nothing was built), and your bank message says plainly that the bird stopped at measurement.
3. If Step 1 justified building: `rg --hidden --no-ignore -n 'search-row:' search/0.1.1/.marrow.typ` — at least one hit.
4. If built: `rg --hidden --no-ignore -n 'origin' core/0.1.1/src/data.typ` — at least one hit (the new row field from "A gap this bird must close").
5. If built: `just test` (from `search/0.1.1`, or wherever its own tests run — confirm with `rg -n '^test:' search/0.1.1/Justfile`) passes, including a test that a narrowed-compile-shaped input (hand-built `rheo-ligaments`, same style as the sibling read bird's tests) produces an `index.json` identical to a full, unnarrowed build's.