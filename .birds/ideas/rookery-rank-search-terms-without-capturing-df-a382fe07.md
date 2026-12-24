---
id: rookery-rank-search-terms-without-capturing-df-a382fe07
short-id: a3
title: Rank search terms without capturing df
priority: 2
labels:
- perf-cold-build
deps: []
closed: true
---
Rewrites `_compress-ranked`'s per-note filter and sort so they no longer create closures that capture the corpus-wide document-frequency dictionary. Its output stays exactly the same, and the ranking pass takes a fraction of its ~2-3s.

Touches: search/0.1.1/src/compress.typ

## Why

`_compress-ranked(toks, body-terms: 48, df-ceiling: 40)` is in `search/0.1.1/src/compress.typ` (anchor: `rg -n -F '#let _compress-ranked(' search/0.1.1/src`, one hit, ~line 168). It builds a corpus-wide `df` dictionary (one entry per distinct term in the whole site, often tens of thousands), then runs `toks.map(ts => { .. })` over every note. Inside that per-note body it creates two closures that capture `df`:
- `let kept = order.filter(t => { let d = df.at(t); .. })`
- `let ranked = kept.sorted(key: t => ( -1 * int(calc.round(100 * tf.at(t) * calc.log(n / df.at(t), base: 2))) ))`

Typst memoizes every closure call and hashes the closure, captures included, into the memo key. A dictionary caches no hash, so each of these freshly created closures hashes all of `df` the first time it is called, twice per note. The sort key closure is then called about 1.26M times on a large real site, each a memoized call. A clean standalone benchmark (`docs/spikes/search-index-off-root.md`, "Clean microbenchmark") measured ranking at about **2-3s** on top of tokenising, for a 1,179-note synthetic corpus. Plain `for` loops are not memoized and capture nothing, so they remove both costs.

The output must not change by a single byte. `search/0.1.1/test/parity.mjs` (`just parity`) pins the Typst ranking rule to the JavaScript one, and the shipped `index.json` must stay identical.

## Steps

1. Set up the benchmark BEFORE editing. It runs outside the flight and compiles only `compress.typ`:
   ```bash
   FLIGHT=/absolute/path/to/your/flight
   BENCH=/tmp/rank-bench && rm -rf $BENCH && mkdir -p $BENCH
   cp "$FLIGHT/search/0.1.1/src/compress.typ" "$FLIGHT/search/0.1.1/src/base.typ" $BENCH/
   cp /tmp/srch-bench/bodies.json $BENCH/   # synthetic 1,179-body corpus left by an earlier spike
   cat > $BENCH/driver.typ <<'TYP'
   #import "compress.typ": _tokenize, _compress-ranked
   #let bodies = json("bodies.json")
   #let toks = bodies.map(_tokenize)
   #let terms = _compress-ranked(toks, body-terms: 48, df-ceiling: 40)
   #metadata(terms) <out>
   TYP
   cd $BENCH && /run/current-system/sw/bin/time -f "%es" typst query --root . driver.typ "<out>" --field value --one > before.json
   ```
   If `/tmp/srch-bench/bodies.json` does not exist, build a corpus instead: write a small script that emits a JSON array of 1,000+ strings of 300-900 words each, drawn from a ~70-word common vocabulary plus a few hundred rarer words, so that `df` has a realistic spread. Say in your report that you did this. Record the time of 2 runs.

2. Edit `_compress-ranked` in the FLIGHT's `search/0.1.1/src/compress.typ`. Keep the function's signature, its `df` loop, and its comment banners (`SORTED BY WEIGHT ALONE ..` and the empty-array `join` note). Replace the per-note `toks.map(ts => { .. })` with a `for ts in toks { .. }` loop that pushes each note's string onto an output array, returned at the end. Inside the loop, replace the `filter` + `sorted(key: ..)` pair with:
   - a `for t in order` loop that skips a term exactly when the old filter dropped it (keeps `d <= 1 or d * 100 <= n * df-ceiling`, with `d = df.at(t)`), and otherwise pushes the pair `(w, t)`, where `w` is the EXACT old key expression `-1 * int(calc.round(100 * tf.at(t) * calc.log(n / df.at(t), base: 2)))`;
   - `let ranked = pairs.sorted(key: p => p.first()).map(p => p.last())`. That key closure captures nothing, so hashing it is cheap.

   `order` is first-appearance order and Typst's `sorted` is stable, which is what the banner relies on for ties; the `(w, t)` pairs keep that order. Do not sort the pairs themselves without a key (`pairs.sorted()`): the banner records that array keys are not reliably comparable here.

3. Rerun the benchmark against the edited file (copy it to `$BENCH/compress.typ` again) into `after.json`, 2 runs, and compare: `cmp $BENCH/before.json $BENCH/after.json`.

## Non-goals

- Do not touch `_tokenize`, `_cached-tokens`, the `df` loop, `.marrow.typ`, or any JavaScript.
- Do not change the constants (48 terms, 40% ceiling) or the weight formula, even to "simplify" it.
- Do not convert other files' closures.

## VERIFY

1. `cmp /tmp/rank-bench/before.json /tmp/rank-bench/after.json` prints nothing (identical output).
2. `cd search/0.1.1 && just check` exits 0. It installs, runs the unit tests and `just parity`. If `pnpm install` is needed, that is fine.
3. Report the before/after benchmark times (2 runs each). Informational; the machine may be shared.