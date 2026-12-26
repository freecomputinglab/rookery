---
id: rookery-supersede-partitions-doc-f61ab1d6
short-id: f6
title: Supersede partitions doc
created-at: 2026-12-26T17:45:57+01:00
priority: 1
labels:
- silos
deps:
- blocked-by:rookery-named-silos-in-core-de2d4a4d
closed: true
closed-at: 2026-12-26T20:04:23+01:00
---
## Goal

Mark `docs/partitions.md` as superseded by named silos in `@rookery/core`, so nobody implements the partition design. Keep the document as a design record; only add a status block and a resolution list.

## What replaced it (state this in the doc, in your own words)

- **Silos, not partitions.** A partition was a per-vertebra `rookery.with(partition: "x")` with single membership. Silos are a plain `#idea` argument bound once with `idea.with(silos: (...))`. Each build picks which silos it admits with `--input rookery-silo=<names>`. An idea is classified by its tags or kind into the first matching silo, else the `fallback` silo, else the build panics. Membership is relative to a build, so an idea with several tags is not ambiguous.
- **Structural, not advisory.** The partition doc enforced refusal inside one compiled document while the private ideas were still placed. Silos reuse core's exclusion gate in `#idea`: an excluded idea is never placed, so no `query()`, package or `#context` block can see it.
- **Boundary.** `--input rookery-boundary=strip|error` chooses between degrading references to excluded ideas (default) or failing the build. `@idea:x` markup references to an excluded idea are always a hard error.
- **Multi-bundle / path-level exclusion** (the doc's last section) is still open. It is a rheo concern, and rheo has a parked bird for path silos.

## Steps

1. In `docs/partitions.md`, directly under the title line (`rg -n '^# Declared partitions' docs`, one hit, line 1), insert a short `> **Status: superseded.**` blockquote of 3-6 lines. Name silos and point readers to the `## Silos` section of `packages/core/0.2.2/readme.md`.
2. Under the heading `## Decisions requested from the operator` (`rg -n '^## Decisions requested from the operator' docs`, one hit, ~line 212), add a `### Resolution` subsection listing, one bullet per numbered decision, how silos settled it: (1) naming and membership: per-build classification, multiple tags allowed, first match wins; (2) default: no selection means everything, an active selection fails closed; (3) scope: named references via `#hyperlink`, `#window` and `#idea-body` are handled, `@idea:x` markup is not; (4) advisory vs structural: the gate is structural with respect to introspection, and path-level exclusion is deferred to rheo.
3. Change nothing else in the document.

## Non-goals

- Do NOT delete or rewrite the existing body of `partitions.md`.
- Do NOT edit any code or other docs.

## VERIFY

1. `rg -n 'Status: superseded' docs/partitions.md` prints one hit.
2. `rg -n '^### Resolution' docs/partitions.md` prints one hit.
3. `rg -n 'rookery-silo' docs/partitions.md` prints at least one hit.

Touches: docs/partitions.md