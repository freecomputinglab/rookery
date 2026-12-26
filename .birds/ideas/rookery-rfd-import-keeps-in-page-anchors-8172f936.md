---
id: rookery-rfd-import-keeps-in-page-anchors-8172f936
short-id: '81'
title: RFD import keeps in-page anchors
created-at: 2026-12-26T23:14:15+01:00
priority: 1
labels:
- silos
- feat-body-labels
deps:
- blocked-by:rookery-copies-of-a-note-body-drop-its-plain-ebeb5f1f
closed: true
closed-at: 2026-12-26T23:25:37+01:00
---
## Goal

Once core lets a body carry plain labels (see the dependency), stop stripping labels and references from imported RFD bodies in `example-rfd/`. Prefix them per RFD instead, so section links and citations inside an RFD work again.

## Background (checked)

- `example-rfd/scripts/import.py`'s `strip_anchors(text)` (`rg -n 'def strip_anchors' example-rfd/scripts`) removes every label definition (`LABEL_LINE`), drops the `@` from references (`AT_REF`), and turns `#link(<x>)[t]` / `#link(label("x"))[t]` into `#[t]` (`LINK_REF`). It skips raw spans through `outside_raw`. Its comment explains the reason: each body is rendered on its minted page and again in windows and listings. The dependency removes that reason.
- Labels are still GLOBAL across the compile. All 86 RFD bodies are placed in situ on one host page, `content/all.typ`, through `#include`, so two RFDs that both define `<_introduction>` still collide in their canonical placement. Every label therefore needs an `r<NNNN>-` prefix: label definitions `<name>`, references `@name`, and `label("name")` calls. Leave backslash-escaped `\<` and `\@` alone, because pandoc emits those as literal text.
- `prepare_docbook` turns AsciiDoc anchors into id-bearing phrases so that pandoc emits labels for them. Keep that.
- `just import` needs network access and the repo-root devShell (asciidoctor, pandoc). It now prints `imported 86 of 86, skipped 0`. `example-rfd/check.sh` runs after `just build`.

Touches: example-rfd/scripts/import.py, example-rfd/check.sh, example-rfd/readme.md

## Steps

1. Replace `strip_anchors` with `prefix_anchors(text, number)`. It rewrites `<name>` to `<r{number:04d}-name>`, `@name` to `@r{number:04d}-name`, and `label("name")` to `label("r{number:04d}-name")`, outside raw spans, using the same `outside_raw` helper. Keep the existing regexes' boundaries, so emails and code are not touched. Call it where `strip_anchors` is called.
2. An `@name` whose label the same body never defines is a dangling reference, and it fails the Typst validation step. Collect the body's defined labels first, and leave any `@name` that is not among them as plain text (drop the `@`), as today.
3. In `check.sh`, add one assertion: at least one built page under `build/html/rfd/` contains an in-page `href="#r0` or `href="...#r0` link. Find a real example after building and pin the shape you see.
4. In `readme.md`'s importing section, replace any sentence saying anchors are stripped with one saying they are prefixed per RFD.

## Done when

`just import` prints `imported 86 of 86, skipped 0`, `just build` exits 0 and its check passes, and `just build-public` passes. `jj status` shows only the Touches files, with no converted content.

## Also: references to headings

Core now drops plain labels from every copy, and a labelled `metadata` keeps its label. In Typst, `@name` on an unnumbered heading fails with "cannot reference heading without numbering", and RFD headings are unnumbered. When a body's `@name` points at a label on a heading, rewrite it to `#link(<r<NNNN>-name>)[<name>]`. If you can't tell what the label sits on, rewrite every prefixed `@name` to that `#link` form. The importer's per-body `typst compile` validation catches anything missed.