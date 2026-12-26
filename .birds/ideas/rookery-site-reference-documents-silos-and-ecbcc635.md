---
id: rookery-site-reference-documents-silos-and-ecbcc635
short-id: ecb
title: Site reference documents silos and boundary modes
created-at: 2026-12-26T20:03:25+01:00
priority: 1
labels:
- austringer
- silos
deps: []
closed: true
closed-at: 2026-12-26T20:04:05+01:00
---
## Goal

The documentation site's reference page (`site/content/reference.typ`) does not mention core's named silos, the `rookery-silo` or `rookery-boundary` inputs, or `#idea-href` returning `none` for an excluded note. `packages/core/0.2.2/readme.md` documents all of them under `## Silos` and its `### Boundary` subsection. Bring the reference in line, briefly, and point to the readme for the detail.

## Background (checked)

- `#idea`'s parameter table: `rg -n '\[`exclude-tags`\],' site/content/reference.typ` (one hit, about line 467). The rows are triples, `[`name`], [types], [description]`.
- `#hyperlink`'s entry ends with a paragraph about excluded ideas: `rg -n 'is a different matter: the body stays' site/content/reference.typ` (one hit, about line 1044).
- `#idea-href`'s entry: `rg -n 'reference\(<idea-href-reference>' site/content/reference.typ` (one hit, about line 570). Its last paragraph begins `#type-none wherever no page is minted`.
- The source of truth is `packages/core/0.2.2/readme.md`. Read its `## Silos` section and `### Boundary` subsection (`rg -n '^## Silos|^### Boundary' packages/core/0.2.2/readme.md`) before writing anything. Describe only what those say.
- `src/window.typ` has a comment telling authors to route links that may be excluded through `#idea-href` (`rg -n '#hyperlink. or .#idea-href. instead' packages/core/0.2.2/src/window.typ`, about line 378). Add one clause there noting that under `rookery-boundary=error` such a reference fails the build.

Touches: site/content/reference.typ, packages/core/0.2.2/src/window.typ

## Steps

1. Add a `silos` row after `exclude-tags` in `#idea`'s table: type #type-dict, one or two sentences on the per-build allow-list selected with `--input rookery-silo=<names>`, the fallback silo, and that an unmatched idea panics. Keep the house register of the neighbouring rows.
2. In `#hyperlink`'s exclusion paragraph, add one sentence: with `--input rookery-boundary=error` the build fails instead.
3. In `#idea-href`'s last paragraph, add that it is also #type-none for an excluded idea, and fails the build under `rookery-boundary=error`.
4. Add the one clause to the `src/window.typ` comment.
5. Build the site per `site/readme.md` (or `site/Justfile`) and confirm it compiles.

## Done when

The site builds, and `rg -n 'rookery-boundary' site/content/reference.typ` finds at least two hits.