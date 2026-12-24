---
id: rookery-bibtex-keeps-braced-author-names-whole-c1c81c88
short-id: c1c
title: Bibtex keeps braced author names whole
created-at: 2026-12-24T10:45:53+01:00
priority: 1
labels:
- feat-idea-kinds
- austringer
- human
deps: []
closed: true
closed-at: 2026-12-24T12:27:31+01:00
---
## Problem

`@rookery/bibtex`'s parser strips every `{` and `}` from a field value (`bibtex/0.2.1/src/parse.typ`, `#let _BRACES = regex("[{}]")`, ~line 11, applied ~lines 39-40). For titles that is right, since `{{Protected Words}}` only protects case. For `author` and `editor` it loses information: `author = {{World Health Organization} and Lind, Anna}` reaches the `citation-author` tag as `World Health Organization and Lind, Anna`. The CSL-JSON converter (`src/standard.typ`, `citation-to-csl`) has a path that turns a braced name into `{literal: ..}`, but real `.bib` input never reaches it, so corporate authors are split into a wrong family/given pair.

## Solution

Keep the information a braced name group carries for name fields. Options:

- Keep the braces in `citation-author`/`citation-editor` tag values and strip them only for display.
- Leave the tags as plain text and add a structured name list (e.g. a list of `{family, given}` or `{literal}`) as the citation's `data`, which the converter reads.

## Decide

- Which of the two, given that tags are the primitive and `data` is owned by at most one kind per idea (CLAUDE.md "Kinds").
- Whether a braced name group anywhere else (e.g. `{von} Neumann`) is handled, or only whole-name braces.

## Done when

`bibtex/0.2.1/test/units.typ` parses `author = {{World Health Organization} and Lind, Anna}` and `citation-to-csl` yields `author: ((literal: "World Health Organization"), (family: "Lind", given: "Anna"))`. `cd bibtex/0.2.1 && just test` and `test/check.sh` pass.
## Decision

Braces stay in the `citation-author`/`citation-editor` tag values verbatim; the CSL converter reads them, display strips them. Only a name wholly wrapped in braces becomes a CSL `literal`; partial braces (`{von} Neumann`) parse as today.

The operator confirmed this bird for an agent.
