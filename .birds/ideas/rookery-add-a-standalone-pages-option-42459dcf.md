---
id: rookery-add-a-standalone-pages-option-42459dcf
short-id: '424'
title: Add a standalone-pages option
created-at: 2026-12-04T11:10:33+01:00
priority: 3
labels:
- feat-standalone-pages-option
deps: []
closed: true
closed-at: 2026-12-04T12:11:09+01:00
---
Touches: core/0.1.1/src/template.typ, core/0.1.1/src/state.typ, core/0.1.1/src/urls.typ, core/0.1.1/src/permalink.typ, core/0.1.1/.marrow.typ, core/0.1.1/demo/no-standalone/rheo.toml, core/0.1.1/demo/no-standalone/Justfile, core/0.1.1/demo/no-standalone/check.sh, core/0.1.1/demo/no-standalone/content/index.typ

## Goal

Add a boolean option `standalone-pages` to `rookery.with(...)` in `@rookery/core` 0.1.1, defaulting to `true`. Every path below is relative to the repo root `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

- `true` (the default): today's behaviour, unchanged. `.marrow.typ` mints one standalone page per idea at `ideas/<slug>.html`.
- `false`: no standalone pages are minted, and no `ideas/index.html` either. An idea's _hat_ (the strip along the top of an idea or window, holding its `[idea:<id>]` name, tags and date) shows the name as plain text, not a link: with no standalone page there is nothing for it to open. Every other link that would have pointed at a standalone page, such as an `@idea:<name>` reference or a window, points at the idea's in-context anchor instead, i.e. the place on its own page where the `#idea` was written.

Why: bower (a literate-programming tool that emits rookery projects) wants a book whose section links land on the section in its chapter, never on an isolated page per section. `hyperlink-target-minted: false` already sends `@idea:<name>` references to the in-context anchor, but nothing stops the pages being minted, and the permalink tab on each idea still targets the standalone page. "Standalone page" is the name rookery's comments already use for these pages (`src/state.typ`, `src/permalink.typ`); the code identifiers say "minted".

## Background you need

- The option pattern to copy is `index-page`: a parameter of `#let rookery(` in `core/0.1.1/src/template.typ`, type-checked by an `assert` in `_validate-config(`, published to a `state` declared in `core/0.1.1/src/state.typ`, and read with `.final()` inside `#context` in `core/0.1.1/.marrow.typ`.
- `.marrow.typ` runs at the rheo bundle root after every page has been compiled. It mints the standalone pages in exactly one loop. The other `for` loops in that file build backlinks and containment maps. They stay as they are.
- Link targets are decided by two helpers in `core/0.1.1/src/urls.typ`, both called from inside `context`:
  - `_note-href(id, handle: auto)` returns the relative path of an idea's standalone page, or `none` when there is no rheo HTML context. Its callers already handle `none`. `idea.typ`'s `let page-href = _note-href(id, handle: resolved-handle)` falls back to the same-page anchor `"#" + id`. `data.typ`'s `href: _note-href(id, handle: handle)` feeds search and todos rows, which render unlinked text for `none` (`todos/0.1.1/src/views.typ` documents this as "rheo with minting off").
  - `_resolve-dest(id, hyperlink-target-minted)` returns either the standalone-page route `"rheo-page:" + ...` or `label(id)`, the in-context anchor. `_permalink`, `#hyperlink`, `#window` and the outline all go through it, so gating these two helpers covers every link site.

## Steps

1. **State.** In `core/0.1.1/src/state.typ`, directly below the `_index-page` declaration (anchor: `rg -n 'let _index-page = state' core/0.1.1/src`, one hit, line 189 at filing), add:
   `#let _standalone-pages = state("rheo-idea-standalone-pages", true)`
   Give it a short banner comment in the style of the one above `_index-page`. It should say that it is default on, that `false` stops `.marrow.typ` minting any per-idea page or the ideas index, and that link helpers then fall back to the in-context anchor.
2. **Option.** In `core/0.1.1/src/template.typ`:
   - Add `standalone-pages: true,` to the `#let rookery(` signature, directly after `index-page: true,` (anchor: `rg -n 'index-page: true,' core/0.1.1/src`, one hit, line 600).
   - Add `standalone-pages` to `_validate-config(`'s parameter list and to its call site, next to `index-page`. Add a bool assert next to `type(index-page) == bool,` (anchor: `rg -n 'type\(index-page\) == bool' core/0.1.1/src`, one hit, line 151), with a message of the same shape.
   - Publish it with `_standalone-pages.update(standalone-pages)` next to `_index-page.update(index-page)` (anchor: one hit, line 757).
   - Import `_standalone-pages` wherever template.typ imports `_index-page` from state.typ.
   - Document the option in the doc-comment block above `#let rookery(`, beside the `hyperlink-target-minted` paragraph (anchor: `rg -n 'hyperlink-target-minted. is .#hyperlink' core/0.1.1/src`), in a few sentences.
3. **Links.** In `core/0.1.1/src/urls.typ`, import `_standalone-pages` from state.typ.
   - `_note-href` (anchor: `rg -n '^#let _note-href' core/0.1.1/src`, one hit, line 29): return `none` at the top when `not _standalone-pages.get()`. Use `.final()` if `.get()` does not see the value set by `#show: rookery.with(..)` at the call site; check by building the demo in step 6.
   - `_resolve-dest` (anchor: `rg -n '^#let _resolve-dest' core/0.1.1/src`, one hit, line 55): when standalone pages are off, treat `minted-route` as `false` throughout, so the function returns `label(id)` in every case.
4. **Hats.** In `core/0.1.1/src/permalink.typ`, every hat is built by `_permalink-tab` (anchor: `rg -n '^#let _permalink-tab' core/0.1.1/src`, one hit, line 160). Its name is `_permalink(id, href: href)` (anchor: `rg -n '^#let _permalink\(id, href: auto\)' core/0.1.1/src`, one hit, line 51), which wraps the id in `link(dest, { ... })`.
   - Give `_permalink` a named parameter `linked: true`. When it is `false`, emit the same outer `span` and the same two inner spans (`label-id` and `label-close`), unchanged, but not wrapped in `link(...)`, and without the `title` attribute. Its text ("Link to this note" / "Open this note's page") would describe a link that is not there.
   - In `_permalink-tab`, pass `linked:` the value of `_standalone-pages`, read in a `context` around the `_permalink(...)` call. Import `_standalone-pages` from state.typ.
   - Do not change any other caller of `_permalink`: a bare permalink standing in prose (a depth-exhausted nested window) is not a hat and keeps its link, which `_resolve-dest` now points in context.
5. **Minting.** In `core/0.1.1/.marrow.typ`:
   - Add `_standalone-pages` to the `#import "@rookery/core:0.1.1": ...` line (anchor: `rg -n '_index-page, ideas' core/0.1.1/.marrow.typ`, one hit, line 92).
   - Wrap the minting loop `for (id, rec) in registry.pairs() {` (anchor: one hit, line 388) so it runs only when `_standalone-pages.final()` is true. Bind the value once near the other `let ... = _x.final()` reads at the top of the `#context` block.
   - Change the ideas-index gate `if _index-page.final() and merged.len() > 0 {` (anchor: one hit, line 978) to also require standalone pages, since the index lists nothing but standalone pages.
   - Add a one-line comment at each gate naming the option.
6. **Demo and check.** Create `core/0.1.1/demo/no-standalone/`, modelled on `core/0.1.1/demo/rheo/`:
   - `rheo.toml`: `version = "0.6.2"`, `content_dir = "content"`, `formats = ["html"]`, and `[packages.rookery]` with `path = "../../../.."`. This path resolves to the checkout, so the build sees this flight's edits.
   - `Justfile`: the `build`, `clean` and `check: clean build` → `./check.sh` recipes, copied from `core/0.1.1/demo/rheo/Justfile`.
   - `content/index.typ`: import `idea` and `rookery` from `@rookery/core:0.1.1`, apply `#show: rookery.with(standalone-pages: false)`, and write two ideas, `#idea("first", title: [First])[See @idea:second.]` and `#idea("second", title: [Second])[Body.]`.
   - `check.sh` (executable, `set -euo pipefail`, same `note`/`fail` style as `demo/rheo/check.sh`). It asserts three things:
     - `build/html/ideas/` does not exist or contains no `.html` file.
     - `build/html/index.html` contains no `href="ideas/` and no `rheo-page:`.
     - `build/html/index.html` contains `href="#`, the in-context link from the reference in `first`.
     - `build/html/index.html` has no `<a` element inside a `data-rookery="label"` span. Grep for `data-rookery="label"><a` (the shape `link()` produces inside the label span) and assert it is absent. Separately, assert `data-rookery="label-id"` is present, so the hat's name is still rendered.

## Non-goals

- Do not change any default. With `standalone-pages` unset, output must be byte-for-byte what it was.
- Do not touch `core/0.1.0`: it is the released version.
- Do not rename `hyperlink-target-minted` or any `minted` identifier, and do not change how `hyperlink-target-minted` behaves when standalone pages are on.
- Do not solve linking to an idea whose page is absent from a narrowed (ligament) compile when standalone pages are off. The `_resolve-dest` ligament branch falls back to the standalone page today, and with the option off there is none. Leave a comment saying so, rather than inventing a new destination.
- Do not edit `demo/rheo`. Its `check.sh` asserts the standalone pages exist and must keep passing as is.

## Uncertainty

`_note-href` and `_resolve-dest` run inside `context` at the call site. I have not confirmed whether `.get()` there already sees the `standalone-pages` value set by the page's own `#show: rookery.with(..)` (it should, since the show rule runs first), or whether `.final()` is needed. Step 6's demo is the test of this. If `index.html` still links `ideas/`, switch to `.final()`.

## Verify

1. `cd /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1 && just test` ends with `units OK`.
2. `cd /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/demo/no-standalone && just check` exits 0 with no `FAIL:` line.
3. `cd /home/lox/code/_tangled/fcl.ohrg.org/rookery/core/0.1.1/demo/rheo && just check` still exits 0 with no `FAIL:` line, which shows the default is unchanged.

## Follow-up for the human, after landing

bower (`/home/lox/code/_fcl/bower`) then adds `standalone-pages: false` to `ROOKERY_OPTIONS` in `src/emit.rs` (anchor: `rg -n 'const ROOKERY_OPTIONS' src`). bower's local builds use `--rookery-path /home/lox/code/_tangled/fcl.ohrg.org/rookery`, so they pick the change up as soon as it lands in the nest. Builds from the git source wait for it to reach the branch they fetch.