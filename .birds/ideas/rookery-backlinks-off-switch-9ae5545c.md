---
id: rookery-backlinks-off-switch-9ae5545c
short-id: '9'
title: Backlinks off switch
priority: 2
labels:
- feat-backlinks-off-switch
deps: []
closed: true
---
## Goal

Give `@rookery/core`'s `rookery(..)` template a new boolean parameter, `backlinks` (default `true`). `#show: rookery.with(backlinks: false)` must STOP the backlink graph being computed at all, not merely hide it.

Today the only user-facing switch, `display-backlinks: false`, is display-only: every `#idea` still walks its whole raw body for outbound links at registration, every `rookery()` call still walks the whole page for page-level links, and `.marrow.typ` still inverts both into backlink maps. Only the final HTML section is skipped. `display-backlinks` cannot be made to gate the harvest, because a single note can opt back in with `#idea(display-backlinks: true)`, and that note needs EVERY other note's links. Hence a separate switch that means "no backlink graph in this vertebra, full stop".

All paths below are relative to `core/0.1.1/` in the rookery repo. Every anchor was checked with the `rg` command given and hit exactly once. Line numbers are as of filing, so treat them as hints only. If an anchor has moved, re-run its `rg` from `core/0.1.1`. If it is gone, report the miss rather than guessing.

Touches: core/0.1.1/src/state.typ, core/0.1.1/src/template.typ, core/0.1.1/src/idea.typ, core/0.1.1/demo/pure/backlinks-off.typ, core/0.1.1/demo/pure/Justfile

## Background the implementer needs

- There are exactly TWO harvest sites, and both must be gated:
  1. `src/idea.typ`, inside `#let idea(`, inside the `#context {` block that builds the registry record `let rec = (`. Anchors: `rg -n -F 'let links = _outbound(body)' src` (idea.typ:410) and `rg -n -F 'let tag-links = _outbound-tag-selectors(body)' src` (idea.typ:416). Both values are stored in `rec` as `links: links,` and `tag-links: tag-links,`. The code already runs inside `context` (it reads `state("rheo-handle").get()` a few lines above), so a `state(..).get()` is legal there.
  2. `src/template.typ`, inside `#let rookery(`: `rg -n -F 'context _page-links-beacon(doc)' src` (template.typ:664). This walks the whole vertebra and emits a `<rookery-page-links>` metadata beacon. Its ONLY consumer is `.marrow.typ`'s page-backlinks loop.
- `.marrow.typ` needs NO change. Its inversion loops (`let backlinks = (:)`, `let page-backlinks = (:)`) iterate `rec.links`, `rec.tag-links` and `_page-links()`. With those empty they do effectively nothing, and the Backlinks footer is already omitted when both lists are empty (`let backlinks-part = if not use-backlinks or (back.len() == 0 and back-pages.len() == 0)`).
- `rookery()` publishes its settings to state BEFORE `doc` is laid out: `rg -n -F '_display-backlinks.update(display.backlinks)' src` (template.typ:576). So an `#idea` in the same vertebra that reads the new state with `.get()` sees this call's value.
- `lib.typ` re-exports every module with `#import "x.typ": *`, so a new `_backlinks` in `state.typ` is visible to `idea.typ`/`template.typ` (both `#import "state.typ": *`) and to demo files importing `/src/lib.typ` with no export-list edit.

## Steps

1. **State.** In `src/state.typ`, directly after `rg -n -F '#let _display-backlinks = state(' src` (state.typ:209), add:
   ```typ
   // Whether this vertebra harvests the backlink graph at all — each note's
   // outbound links at registration and the page's own links. `false` is
   // `rookery.with(backlinks: false)`: nothing is harvested, so `.marrow.typ`
   // has nothing to invert and no minted page gets a Backlinks section.
   // Stronger than `_display-backlinks`, which only hides the section.
   #let _backlinks = state("rheo-idea-backlinks", true)
   ```
   Keep the comment in this repo's style: present tense, what it is and why. No history, no issue ids.

2. **Parameter.** In `src/template.typ`'s `#let rookery(` signature, add `backlinks: true,` on its own line directly above `page-titles: "title",` (`rg -n -F 'page-titles: "title",' src`, template.typ:468).

3. **Validation and conflict.** In `rookery()`'s body, find the document-wide display resolution. `rg -n -F "\"#rookery's\"," src` hits template.typ:491, the last argument of `let display = _resolve-display(`. Right AFTER that `_resolve-display(..)` call closes and BEFORE the following `let display = display + (` block, add two asserts:
   - `type(backlinks) == bool`, with the message `"@rookery/core: `backlinks` must be a boolean — got " + repr(backlinks)`.
   - `backlinks or display.backlinks != true`, with a message saying that `display-backlinks: true` needs the backlink graph and cannot be combined with `backlinks: false`. At this point `display.backlinks` is still `auto` unless the user set it, so only an EXPLICIT `true` trips this.

4. **Default display follows the switch.** In the same function, change `rg -n -F 'backlinks: if display.backlinks == auto { true }' src` (template.typ:500) so `auto` resolves to `backlinks` instead of `true`:
   ```typ
   backlinks: if display.backlinks == auto { backlinks } else { display.backlinks },
   ```

5. **Publish.** Directly after `_display-backlinks.update(display.backlinks)` (template.typ:576), add `_backlinks.update(backlinks)`.

6. **Gate the page beacon.** Replace `context _page-links-beacon(doc)` (template.typ:664) with:
   ```typ
   if backlinks { context _page-links-beacon(doc) }
   ```
   Leave the comment block above it as it is. Add one short line to it saying the beacon is skipped under `backlinks: false`.

7. **Gate the note harvest.** In `src/idea.typ`, replace the two harvest statements (anchors in Background, item 1) so they produce empty arrays when the state is off. Do this without changing what they compute when it is on:
   ```typ
   let harvest = _backlinks.get()
   let links = if harvest {
     _outbound(body)
       .filter(t => t.starts-with(_pfx()) and t != id)
       .dedup()
   } else { () }
   ```
   and
   ```typ
   let tag-links = if harvest { _outbound-tag-selectors(body) } else { () }
   ```
   Also right after `let harvest = ..`, add `assert(harvest or display.backlinks != true, message: ..)`. Say in the message that `#idea(display-backlinks: true)` cannot show backlinks in a vertebra using `rookery.with(backlinks: false)`. `display` is the `#idea`'s own resolved display dictionary (from `let display = _resolve-display(` near the top of `#let idea(`), and its `backlinks` is `auto` unless set on this note. Keep the existing comments above both statements, and extend them by at most one line each.

8. **Fixture.** Create `demo/pure/backlinks-off.typ`, modelled on `demo/pure/idea-key.typ` (same header style, and the same import from `"../../src/lib.typ"`):
   ```typ
   #import "../../src/lib.typ": idea, idea-key, rookery, window, _registry
   #show: rookery.with(backlinks: false)

   #idea(<b>)[Target note.]
   #idea(<a>)[Links to b: #window("b")]

   #context {
     let reg = _registry.final()
     assert.eq(reg.at(idea-key("a")).links, ())
     assert.eq(reg.at(idea-key("a")).tag-links, ())
     assert.eq(query(<rookery-page-links>).len(), 0)
   }
   ```
   Give it a header comment of 2–4 lines saying what it proves: under `backlinks: false`, no outbound links are recorded and no page-links beacon is emitted. If `#window("b")` inside `#idea(<a>)` fails to compile for a reason unrelated to this change, use `#hyperlink(<b>)` instead and say so in your report.

9. **Wire it into the demo build.** In `demo/pure/Justfile`'s `build:` recipe, add this line directly after the one matching `rg -n -F 'display-parity.typ build/display-parity.html' demo/pure` (Justfile:51):
   ```
       typst compile --features html --format html --root ../.. backlinks-off.typ build/backlinks-off.html
   ```
   Add one sentence to the recipe's HEADER comment (the `#` lines above `build:`, never inside the recipe body) noting that `backlinks-off.typ` is HTML only because it asserts only on the registry.

## Non-goals

- Do NOT edit `.marrow.typ`. Its loops cope with empty data, and it is out of scope.
- Do NOT change `display-backlinks` semantics beyond step 4's default, and do NOT touch `#window`'s `backlink:` or `display-backlinks:` parameters.
- Do NOT stop `#window` emitting its `rookery-window` metadata marker. `bib.typ`'s citation scan reads that same marker independently of backlinks, and removing it breaks citations inside windows.
- Do NOT touch any other package (`search`, `todos`, etc.). None of them read `links`, `tag-links` or `_page-links`.
- Do NOT touch `core/0.1.0/`.
- Do NOT add `// ---- … ----` section banners, or comments that describe history or name a bird.

## Verify

Run from `core/0.1.1/`:

1. `just test`: prints `units OK`.
2. `cd demo/pure && just build`: exits 0. This compiles the new `backlinks-off.typ`, so its three `assert.eq`s pass, and every existing root still builds, including `display-parity.typ`, which uses `display-backlinks: false` on `#idea`/`#window` under a default `rookery`.
3. Conflict check: make a throwaway file OUTSIDE the tree, e.g. `/tmp/bl-conflict.typ`, containing `#import "/src/lib.typ": rookery` and `#show: rookery.with(backlinks: false, display-backlinks: true)`. Run `typst compile --features html --format html --root . /tmp/bl-conflict.typ /tmp/out.html` from `core/0.1.1`. If `--root` rejects a file outside the root, put the file in `demo/pure/` instead, compile it with `--root ../..` and delete it afterwards. It must FAIL with the step-3 message. Delete the throwaway file afterwards.
4. `rg -n -F 'rheo-idea-backlinks' src` shows exactly one hit, in `state.typ`.

## Human follow-up (not for the worker)

Under rheo, confirm on a real project that `rookery.with(backlinks: false)` yields minted note pages with no Backlinks footer, and that the Context footer is unaffected. This needs `~/.cache/typst/packages/rookery/core/0.1.1` to be a symlink into this checkout, per the repo's CLAUDE.md, so it cannot run inside a flight.