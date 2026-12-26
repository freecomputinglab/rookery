---
id: rookery-pagefind-markup-on-minted-pages-7bc44a96
short-id: 7bc
title: Pagefind markup on minted pages
created-at: 2026-12-26T18:13:10+01:00
priority: 3
labels:
- feat-search-pagefind
deps: []
closed: true
closed-at: 2026-12-26T19:57:57+01:00
---
## Goal

Make `@rookery/core`'s HTML ready for [Pagefind](https://pagefind.app), a static full-text indexer that runs over a built site after `rheo compile`. Three attributes:

1. `data-pagefind-body` on each minted note page's own body, so Pagefind indexes ONLY note pages and only their bodies. Pagefind skips every page that lacks this attribute once any page has it, so vertebra pages, listings and nav are left out.
2. `data-pagefind-meta="id:<note id>"` on that same element, so a Pagefind result carries the rookery note id (e.g. `idea:flat-ids`) and the search package can map it back to its index row.
3. `data-pagefind-ignore="all"` on every `#window` wrapper, so text transcluded from OTHER notes is not indexed as part of the page that embeds it.

These are plain HTML attributes. Core gains no Pagefind dependency, and nothing changes visually.

## Background (already true in the code; checked before filing)

`packages/core/0.2.2` is the unreleased dev version. Edit it in place and create no new version directory.

- **Minted page body.** In `packages/core/0.2.2/.marrow.typ`, the per-note mint loop (`rg -n 'for \(id, rec\) in \(if standalone-pages' packages/core/0.2.2`, one hit, about line 418) builds the page body as an `html.elem("div", ...)` whose attrs line is found by `rg -n 'data-rookery: "page-body"\) \+ gutter-attrs' packages/core/0.2.2` (one hit, about line 610). The line reads `attrs: _themed((class: _c("page-body"), data-rookery: "page-body") + gutter-attrs + bib-attrs),`. `id` is the loop variable in scope there and holds the full note id string (e.g. `idea:flat-ids`).
- **Window wrappers.** There are exactly two elements with `data-rookery: "window"`. Find them with `rg -n 'data-rookery: "window"' packages/core/0.2.2/src` (two hits): `src/window.typ` about line 684 (the plain variant inside `#idea-body`) and `src/transclusion.typ` about line 264 (the chromed window, an attrs dictionary `(class: win-cls.join(" "), data-rookery: "window")`).
- **Pagefind meta syntax.** `data-pagefind-meta="id:idea:foo-bar"` parses as key `id`, value `idea:foo-bar`, because Pagefind splits at the FIRST colon. This was confirmed with pagefind 1.6.0: the fragment's JSON carried `"meta":{"id":"idea:foo-bar",...}`.
- **Pagefind attribute values.** `data-pagefind-body` needs no value. In Typst write it as `"data-pagefind-body": ""` (an empty string). Pagefind tests only for the attribute's presence.
- `demo/rheo/check.sh` is a grep-based assertion script over that demo's built output, run by `just check` in `packages/core/0.2.2/demo/rheo`. The demo resolves `@rookery` from this checkout (`[packages.rookery] path = "../../../.."` in its `rheo.toml`), so it builds against your edits. `demo/rheo/content/relations.typ` contains `#window` calls.

## Steps

1. In `.marrow.typ`, add `"data-pagefind-body": ""` and `"data-pagefind-meta": "id:" + id` to the page-body div's attrs dictionary. Change the line to `attrs: _themed((class: _c("page-body"), data-rookery: "page-body", "data-pagefind-body": "", "data-pagefind-meta": "id:" + id) + gutter-attrs + bib-attrs),`.
2. In `src/window.typ` and `src/transclusion.typ`, add `"data-pagefind-ignore": "all"` to both `data-rookery: "window"` attrs dictionaries.
3. Add one short comment beside the page-body attrs saying what the two `data-pagefind-*` attributes are for (Pagefind indexes only marked bodies, and the meta carries the note id back to `@rookery/search`). Add one beside one of the window wrappers saying a transclusion is indexed on its own note's page, not the embedding one. Present tense, per the repo's comment style.
4. In `demo/rheo/check.sh`, before the final `if [ "$fail" -ne 0 ]` block, add a numbered check in the file's existing style. Assert that `build/html/ideas/root-note.html` contains `data-pagefind-body` and `data-pagefind-meta="id:idea:root-note"`, and that some built file contains `data-pagefind-ignore="all"` (`grep -rlq 'data-pagefind-ignore="all"' "$H"`). Use `note` for failures, like its neighbours. Print an `echo "  pagefind: ..."` summary line in the same style as the existing ones.
5. In `packages/core/0.2.2/readme.md`, add a short paragraph (3-5 sentences) saying minted pages carry Pagefind markup: what the three attributes do, and that running `pagefind --site <build>/html` after `rheo compile` builds a full-text index of note bodies. Put it in the section that documents minted pages. Find candidates with `rg -n '^## ' packages/core/0.2.2/readme.md` and pick the heading about minted/standalone pages. If none fits, add a `## Full-text indexing` section immediately before `## Syndication`.

## Non-goals

- Do NOT add Pagefind to any flake, Justfile or build step.
- Do NOT add `data-pagefind-filter` or any other Pagefind attribute.
- Do NOT touch `@rookery/search` or any package other than core 0.2.2.
- Do NOT mark vertebra pages, listings or the minted page's head/footer.

## VERIFY

1. `cd packages/core/0.2.2 && just test` ends with `units OK`.
2. `cd packages/core/0.2.2/demo/rheo && just check` ends with `demo/rheo OK` and prints the new `pagefind:` line. This needs `rheo` on PATH. If it is absent, say so in your report rather than skipping silently.

Touches: packages/core/0.2.2/.marrow.typ, packages/core/0.2.2/src/window.typ, packages/core/0.2.2/src/transclusion.typ, packages/core/0.2.2/demo/rheo/check.sh, packages/core/0.2.2/readme.md