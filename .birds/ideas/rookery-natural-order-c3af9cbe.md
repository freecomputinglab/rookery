---
id: rookery-natural-order-c3af9cbe
short-id: c3
title: natural order
created-at: 2026-12-08T20:45:27+01:00
priority: 3
labels:
- feat-search-natural-order
deps: []
closed: true
closed-at: 2026-12-08T20:46:20+01:00
---
In a browse listing of `@rookery/search` (an empty query, or one with only `tags:` clauses), ties break by the note's title in **natural order** before falling back to id, so numbered titles list as `§1`, `§1.2`, `§2`, `§10`, not `§1`, `§10`, `§2`. This applies to every rookery: numbered titles are common.

Touches: search/0.1.1/src/score.js, search/0.1.1/src/rank.typ, search/0.1.1/test/search.test.mjs, search/0.1.1/test/parity.typ, search/0.1.1/readme.md

## Why

A rookery's browse listing currently orders ties by date (newest first, undated last) and then by id, i.e. by slug. Many rookeries (bower's books, for one) number their notes in the title (`§4.13.2 Configuration errors`), and readers expect that order when they open the search modal and see every note. The number lives only at the start of the title. There is no separate number field and none is wanted.

## Facts (pre-researched)

All paths relative to `/home/lox/code/_tangled/fcl.ohrg.org/rookery/search/0.1.1`.

- The ranking rule exists twice, kept equal by `just parity`: JavaScript `searchSplit` in `src/score.js` and Typst `_rank` in `src/rank.typ`.
- **JavaScript.** The final sort is (anchor `rg -n -F '(hasText ? 0 : dateCmp(a, b)) ||' src`, one hit, score.js:206, in `searchSplit`):
  ```js
  out.sort(
    (a, b) =>
      tier(a) - tier(b) ||
      b.score - a.score ||
      (hasText ? 0 : dateCmp(a, b)) ||
      (a.id < b.id ? -1 : a.id > b.id ? 1 : 0),
  );
  ```
  `dateCmp` and its comment sit just above it (anchor `rg -n -F 'A tree with a text clause breaks' src`, one hit, score.js:113). A JavaScript row's title is `row.text` (`#search-index` in `src/corpus.typ` writes `text: e.label`, anchor `rg -n -F 'let row = (id: e.id, name: e.name, text: e.label)' src`, one hit).
- **Typst.** In `_rank`, the browse branch (no text clause) buckets `name-hits` by date and walks the buckets newest first, ending `ordered + undated` (anchor `rg -n -F 'ordered + undated' src`, one hit, rank.typ:155). Ties inside each bucket and inside `undated` currently fall to incoming order, which is id order because `ideas()` delivers rows sorted by id (header comment, anchor `rg -n -F 'ROWS MUST ARRIVE IN ID ORDER' src`, one hit). A Typst row's title is `e.label`.
- The real-search branch (a text clause present) is NOT changed: there, ties stay by id in JS and by incoming order in Typst, exactly as now.
- **The natural key** is the title with every run of ASCII digits left-padded with zeros to 10 characters (a run already 10 or longer is left as is), compared as a plain string. It is identical in both languages, and plain string comparison agrees between them for these titles:
  - JS: `const naturalKey = (s) => (s ?? "").replace(/\d+/g, (d) => d.padStart(10, "0"));`
  - Typst: `let _natural-key(s) = (if s == none { "" } else { s }).replace(regex("\d+"), m => { let d = m.text; if d.len() >= 10 { d } else { "0" * (10 - d.len()) + d } })`
  
  With it, `"§1 Bower" < "§1.2 Books" < "§2 X" < "§10 Y"` and `"§4.2" < "§4.13"`. A space sorts before `.`, so `§4.13 Configuration` comes before `§4.13.1 …`.
- **Tests.** `test/search.test.mjs` has `ties within a tier break on id` (anchor `rg -n -F 'ties within a tier break on id' test`, one hit; a text query with identical titles, so it still holds) and `bare \`tags:x\` with no residual text` (anchor `rg -n -F 'with no residual text' test`, one hit; titles `Delta`/`Echo` already in natural order, so it still holds). The parity fixture `test/parity.typ` has `#let tier-rows = (` (anchor `rg -n -F '#let tier-rows = (' test`, one hit) and the case list labelled `<tier-parity>` (anchor `rg -n -F '<tier-parity>' test`, one hit). In fixture rows, `text` and `label` can differ, so any row a new browse case orders must have `text` equal to `label`.
- `just check` in this package builds, then runs `test/units.typ`, `node --test test/*.test.mjs` and `node test/parity.mjs`. `dist/` is a build output, not committed.

## Steps

1. **JS.** In `src/score.js`, add `naturalKey` (above) next to `dateCmp`, plus a `naturalCmp(a, b)` comparing `naturalKey(a.text)` and `naturalKey(b.text)` with `<`/`>` (not `localeCompare`, so it matches Typst's string order). In the sort, the browse slot becomes `(hasText ? 0 : dateCmp(a, b) || naturalCmp(a, b))`, keeping the id comparison last. Extend `dateCmp`'s comment: a browse listing breaks remaining ties by title in natural order (digit runs compared as numbers), then by id.
2. **Typst.** In `src/rank.typ`, add `_natural-key` (above). In `_rank`'s browse branch, order each date bucket and `undated` by `e => (_natural-key(e.at("label", default: none)), e.at("id", default: ""))` (Typst's `sorted(key: ...)` compares arrays element by element). Update the branch's comment and the header's `ROWS MUST ARRIVE IN ID ORDER` paragraph: browse ties now break explicitly by natural title then id, while real-search ties still lean on incoming id order.
3. **JS tests.** In `test/search.test.mjs`, add a test: rows (in id order) titled `"§10 Ten"`, `"§2 Two"`, `"§1.2 One two"`, `"§1 One"`, with `body: ""` and no `created`; `search(rows, "", null)` returns them as `§1`, `§1.2`, `§2`, `§10`. Add a second one showing that a dated row still comes before undated ones whatever its title.
4. **Parity.** In `test/parity.typ`, add rows to `tier-rows` (keep the array in id order; `text` equal to `label`) whose labels are numbered out of natural order, and a `<tier-parity>` case with query `""` (and no limit) that lists them. Follow the existing case shape in that array.
5. **Readme.** In `readme.md`, where the browse listing's order (newest first, undated last) is described (`rg -n -i 'undated' readme.md`), add that ties then break by title in natural order, so `§2` comes before `§10`.
6. `just check`, then VERIFY.

## Non-goals

- Do not change ordering when the query has a text clause.
- Do not add a number field to index rows, and no option to turn this off.
- Do not touch other packages (`todos` uses `search`; if its tests break only because a browse listing's order changed, report it, and do not edit `todos`).
- Do not commit `dist/`. Do not run jj or git.

## VERIFY

From the flight's `search/0.1.1`:
1. `just check` passes, printing `parity OK` and `tier parity OK`.
2. `node --test test/search.test.mjs` passes, including the new natural-order test.
3. `rg -n 'naturalKey' src/score.js` and `rg -n '_natural-key' src/rank.typ` each print at least one line.
4. `bd status <this bird>` prints `in_flight` before alighting.

Human follow-up after landing: run `just build` in `/home/lox/code/_tangled/fcl.ohrg.org/rookery/search/0.1.1` so `dist/lib.js`, which bower's books load through `~/.cache/typst/packages/rookery/search/0.1.1`, carries the change.