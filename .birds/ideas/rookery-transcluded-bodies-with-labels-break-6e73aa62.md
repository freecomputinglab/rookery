---
id: rookery-transcluded-bodies-with-labels-break-6e73aa62
short-id: 6e
title: Transcluded bodies with labels break the build
created-at: 2026-12-26T20:08:27+01:00
priority: 1
labels:
- austringer
- silos
- human
deps: []
closed: true
closed-at: 2026-12-26T23:10:48+01:00
---
## Problem

A note body is rendered more than once in one compile: on its minted page, and again in each `#window`, listing or `#idea-body` that transcludes it. A Typst label defined inside the body (`<intro>`) therefore occurs several times, and Typst fails the build with `label occurs multiple times` as soon as anything references it. Importing Oxide's RFDs into `example-rfd/` hit this at once: one label occurred 29 times in the 80-RFD build. The importer now strips every label and `@ref` from converted bodies, which loses all in-page anchors and section cross-references.

## Decision wanted

How should `@rookery/core` let a body carry its own labels?
- (a) Scope labels per rendering: transclusion wraps the body so that its labels are renamed or suppressed in every rendering except the canonical one (the minted page).
- (b) Expose a "being transcluded" flag (state or argument) that a body or a decorator can check, and leave label handling to authors.
- (c) Document it as unsupported: bodies must not define labels, and tools like the importer strip them.

## Where

- Transclusion is in `packages/core/0.2.2/src/window.typ` and `src/transclusion.typ` (`rg -n 'data-rookery: "window"' packages/core/0.2.2/src`).
- The importer's workaround is in `example-rfd/scripts/import.py` (`rg -n 'def strip_anchors' example-rfd/scripts`).

## Decision

(a) Scope labels per rendering. Transclusion renames or suppresses a body's labels in every rendering except its canonical one, the in-situ placement (the minted page is itself a copy, as with `#labelled`), so a body may define labels freely. Once core supports this, the RFD importer can keep in-page anchors.