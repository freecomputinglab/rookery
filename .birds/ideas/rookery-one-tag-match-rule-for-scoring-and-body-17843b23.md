---
id: rookery-one-tag-match-rule-for-scoring-and-body-17843b23
short-id: '17'
title: One tag-match rule for scoring and body gating
created-at: 2026-12-26T20:00:14+01:00
priority: 1
labels:
- austringer
- feat-search-pagefind
deps: []
closed: true
closed-at: 2026-12-26T20:02:15+01:00
---
## Goal

`@rookery/search` decides whether a row's tags satisfy a `tags:` atom in three places that must agree: `evalTagQuery` in `src/tagquery.js`, `_resolve` in `src/score.js`, and `gateRow` in `src/body.js`. Each has its own copy of the same expression. Move it into one exported helper in `tagquery.js` so the copies cannot drift. This is a pure refactor with identical behaviour.

## Background (checked)

`packages/search/0.2.3` is unreleased. Edit it in place.

- `rg -n 'tags.some\(\(tg\) => tg === value \|\| tg.startsWith\(value\)\)' packages/search/0.2.3/src` gives three hits, one each in `tagquery.js` (`evalTagQuery`), `score.js` (`_resolve`) and `body.js` (`gateRow`). Each reads `value === "" || tags.some((tg) => tg === value || tg.startsWith(value))` with `tags` already folded.
- `score.js` and `body.js` both already import from `./tagquery.js`, and `tagquery.js` imports neither of them, so putting the helper in `tagquery.js` adds no new import edge.
- `tagquery.js` and `score.js` have Typst twins (`src/tagquery.typ`, `src/score.typ`), pinned by `just parity`. The twins need no edit because the rule is unchanged. Keep the "AN EMPTY VALUE IS NO CONSTRAINT" comment and move it onto the helper.

Touches: packages/search/0.2.3/src/tagquery.js, packages/search/0.2.3/src/score.js, packages/search/0.2.3/src/body.js

## Steps

1. In `tagquery.js`, add and export `tagMatches(tags, value)`, returning `value === "" || tags.some((tg) => tg === value || tg.startsWith(value))`, with the moved comment above it. Use it in `evalTagQuery`.
2. In `score.js` (`_resolve`) and `body.js` (`gateRow`), import `tagMatches` from `./tagquery.js` (extend the existing import) and use it.
3. Leave `typst.toml`'s `js_scripts` order alone. `tagquery.js` already precedes both files.

## Done when

The `rg` above finds exactly one hit, in `tagquery.js`. `node --test test/*.test.mjs`, `just parity` and `just build` all pass.