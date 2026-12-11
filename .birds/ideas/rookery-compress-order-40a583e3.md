---
id: rookery-compress-order-40a583e3
short-id: '40'
title: compress order
created-at: 2026-12-08T20:09:49+01:00
priority: 3
labels:
- fix-compress-order
deps: []
closed: true
closed-at: 2026-12-08T20:11:16+01:00
---
Touches: search/0.1.1/src/compress.typ, search/0.1.1/test/units.typ

## Goal

`_compress-corpus` in `search/0.1.1/src/compress.typ` works when called. Today every call fails:

```
error: unknown variable: _compress-ranked
    ┌─ src/compress.typ:131:2
131 │   _compress-ranked(bodies.map(_tokenize), body-terms: body-terms, df-ceiling: df-ceiling)
```

A Typst closure can only use bindings defined ABOVE it in the file. `#let _compress-corpus`
(compress.typ:130) calls `_compress-ranked`, which is defined later (`#let _compress-ranked`,
compress.typ:168, ending at the `}` on line 253).

This was reproduced at filing time by compiling a file that does
`#import "/src/compress.typ": *` and calls `_compress-corpus(("alpha beta gamma",))`.
The error above is the result.

The bug is reachable in real builds. `#search-index` takes the uncached inline path, and calls
`_compress-corpus`, under rheo whenever it is given `tags:` or non-default
`body-terms:`/`df-ceiling:` values. For example, `#search-index(mode: "inline", tags: "note")`
fails this way. No test covers that path, which is why it went unnoticed.

## Steps

All paths relative to `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

1. In `search/0.1.1/src/compress.typ`, MOVE `#let _compress-corpus(...) = { ... }`, together
   with the whole comment block directly above it, to directly after the closing `}` of
   `#let _compress-ranked`.
   - The comment block begins at the line
     `// The corpus-wide pass: \`bodies\` in, one space-joined term string per body out,`
     (anchor `rg -n 'The corpus-wide pass: .bodies. in' search`, one hit, compress.typ:115).
   - The function is anchored by `rg -n '^#let _compress-corpus' search` (one hit, line 130).
   - The end of `_compress-ranked` is the first line consisting of just `}` after
     `rg -n '^#let _compress-ranked' search` (one hit, line 168).

   Change nothing inside the moved text or the function bodies.
2. `_compress-ranked`'s own comment (anchor
   `rg -n 'The weighting half of .\_compress-corpus.' search`) says
   "`_compress-corpus` above is this function with the tokenize step re-attached". Change
   "above" to "below".
3. In `search/0.1.1/test/units.typ`, add `_compress-corpus` to the import list
   `#import "/src/lib.typ": (_cached-tokens, _compress-ranked, _row-path, _tokenize)` (anchor
   `rg -n 'import "/src/lib.typ": \(_cached-tokens' search`). Then add a check, beside the
   existing `_compress-ranked` checks, that `_compress-corpus` equals `_compress-ranked` over
   the tokenized bodies:
   ```typst
   #let corpus-bodies = ("Alpha beta gamma delta.", "Beta gamma epsilon zeta.")
   #assert.eq(
     _compress-corpus(corpus-bodies, body-terms: 48, df-ceiling: 40),
     _compress-ranked(corpus-bodies.map(_tokenize), body-terms: 48, df-ceiling: 40),
   )
   ```
   If `src/lib.typ` does not expose `_compress-corpus` (the import fails), import it from
   `/src/compress.typ` instead and say so in the report.

## Not to do

- Do not change any function's behaviour, signature or default.
- Do not reorder anything else in compress.typ.

## Verify

From `/home/lox/code/_tangled/fcl.ohrg.org/rookery/search/0.1.1`. `just check`'s `pnpm install` fails on NixOS
because of the `packageManager` pin, so run its steps directly:

1. `typst compile --features html --root . --format pdf test/units.typ /dev/null` succeeds.
2. `pnpm --pm-on-fail=ignore run build` succeeds, then `node --test test/*.test.mjs` reports
   `fail 0`, and `node test/parity.mjs` prints its four `OK` lines.
3. From `demo/rheo`: `just check` ends with `demo/rheo OK`.