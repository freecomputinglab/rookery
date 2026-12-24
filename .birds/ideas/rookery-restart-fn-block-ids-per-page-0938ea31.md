---
id: rookery-restart-fn-block-ids-per-page-0938ea31
short-id: '09'
title: Restart fn-block ids per page
priority: 1
labels:
- incremental-compile
deps: []
closed: true
---
Restarts rookery's footnote-block counter at the start of every output page, so footnote and sidenote ids (`fn-<b>-<k>`, `sn-<b>-<k>`) come out the same in a narrowed `rheo watch` rebuild as in a full build.

Touches: core/0.1.1/src/template.typ, core/0.1.1/.marrow.typ, core/0.1.1/src/state.typ

## Why

`_fn-block` (`core/0.1.1/src/state.typ`; `rg --hidden --no-ignore -n '#let _fn-block = counter\("rheo-idea-fn-block"\)' core/0.1.1`, one hit) numbers every rendered idea box. Its comment says it is document-wide and never resets. `_fn-block.step()` runs once per box in `core/0.1.1/src/bib.typ` (`rg --hidden --no-ignore -n '_fn-block.step\(\)' core/0.1.1/src`, one code hit; a second hit is a comment). The value `b` becomes the block part of every footnote id: `_fn-block-html(notes, b)` (state.typ) builds `id: "fn-" + tag` and `"sn-" + ..` with `tag = str(b) + "-" + str(n)`. Package code is git-ignored: search with `rg --hidden --no-ignore` from the rookery root.

rheo compiles a whole project as one Typst document, so `b` counts boxes across every page before this one. A narrowed rebuild compiles only a few pages, so the same note gets different ids. Measured on a large real site: `sn-2-1` in a narrowed rebuild against `sn-194-1` in a full build of the same tree. The links still work, because ids and their references agree within a page, but narrowed and full output can never be byte-identical, which is the check every narrowing change is gated on.

The counter exists so that two renderings of the SAME body on one page (its own `#idea` plus a `#window` on it) get distinct ids. That only needs uniqueness WITHIN a page. rheo already restarts Typst's own footnote counter per page for the same reason: `rheo-page-init` in `/home/lox/code/_fcl/rheo/crates/core/src/typ/rheo.typ` runs `counter(footnote).update(0)`.

Every output page rookery produces starts in one of two places:
- a vertebra's own page, under `#show: rookery.with(..)`, the `#let rookery(` template in `core/0.1.1/src/template.typ` (`rg --hidden --no-ignore -n '^#let rookery\($' core/0.1.1/src`, one hit). Its body is emitted by the statement `show cite: _margin-cite` on the line directly above `if refs {` (`rg --hidden --no-ignore -n '^  show cite: _margin-cite$' core/0.1.1/src/template.typ`, one hit; a second, commented mention sits a few lines above it).
- a minted page in `core/0.1.1/.marrow.typ`, via `rheo-document(` (two calls: the per-note page, whose body argument is `if tpl == none { page } else { tpl(id: id, note: rec, page) }`, and the ideas index, whose body argument is `if tpl == none { page } else { tpl(id: none, note: (:), page) }`; `rg --hidden --no-ignore -n 'if tpl == none \{ page \}' core/0.1.1/.marrow.typ`, two hits).

## Steps

1. In the `rookery(..)` template, emit `_fn-block.update(0)` immediately before that `show cite: _margin-cite` statement, so it precedes `doc` on every vertebra's page.
2. In `.marrow.typ`, prefix both `rheo-document(` body arguments with `_fn-block.update(0)`, i.e. `_fn-block.update(0) + if tpl == none { page } else { .. }` (keep each original `tpl(..)` call exactly as it is). Add `_fn-block` to `.marrow.typ`'s `@rookery/core:0.1.1` import line if it is not already imported (`rg --hidden --no-ignore -n '#import "@rookery/core:0.1.1": _registry' core/0.1.1/.marrow.typ`).
3. Rewrite `_fn-block`'s comment in `state.typ` to state the present contract: restarted at the start of every output page (both places above), unique within a page, and why that is enough.
4. Comments follow this repo's style: present tense, no tracker ids, no history.

## Non-goals

- Do not change the id format (`fn-<b>-<k>`, `sn-<b>-<k>`, `fnref-..`), `_fn-block-html`, or `bib.typ`.
- Do not touch rheo or any other package.

## VERIFY

1. From `core/0.1.1`: `just test` prints `units OK`.
2. From `core/0.1.1/demo/rheo`: `just check` prints `demo/rheo OK`. Its footnote assertions match `fn-(\d+)-(\d+)` and `fnref-{block}-..` per page, so they cover both uniqueness and agreement within a page.
3. Orchestrator only, not the worker: on a copy of a large real site pointed at the flight, a full build still converges in 5 iterations, and after a body edit a narrowed rebuild's footnote ids match a full build's.