---
id: rookery-decide-whether-bibtex-translator-is-a-d72cf90a
short-id: d72
title: Decide whether bibtex translator is a name field
created-at: 2026-12-24T12:26:18+01:00
priority: 1
labels:
- austringer
- human
deps: []
closed: true
closed-at: 2026-12-24T12:32:56+01:00
---
`translator` appears in `bibtex/0.2.1/src/view.typ`'s field list but is not in `_NAME-FIELDS` (`src/parse.typ`), so its braces are stripped and it is absent from the CSL converter (`src/standard.typ`). Decide: make it a name field (braces kept, `citation-translator` tag, CSL `translator`), or leave it plain text. Then extend `_NAME-FIELDS`, the tags and the converter accordingly, with a unit test.
## Decision

Name field: braces kept verbatim like author/editor (add to `_NAME-FIELDS`), a `citation-translator` tag, exported as CSL `translator`, with a unit test. Touches: bibtex/0.2.1/src/{parse,lib,standard,view,format}.typ, bibtex/0.2.1/test/units.typ, bibtex/0.2.1/schema.json if it lists citation tags.

The operator confirmed this bird for an agent.
