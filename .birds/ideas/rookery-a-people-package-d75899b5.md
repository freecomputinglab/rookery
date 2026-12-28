---
id: rookery-a-people-package-d75899b5
short-id: d75
title: A people package
created-at: 2026-12-28T16:16:36+01:00
priority: 3
labels:
- feat-people
- human
deps: []
closed: false
---
Rookery has no notion of a person. Sites that keep people as ideas define the kind themselves: waterline's `person` is `page-family("person")` in its `rookery/_lib/template.typ` (around line 2017), which adds the base tag `person` and nothing else, so there are no fields, no schema and no standard export. Relations between people are worse off. The only way to say "Stephen Chong knows Shriram Krishnamurthi" is a sentence in the body (`Knows @idea:krishnamurthi-shriram.`), which core records as an untyped reference: it makes a backlink, but nothing can tell that edge from any other mention, list who knows whom, or query it. A label in a tag value (`tags: (knows: (<idea:x>,))`) is accepted and stored, but makes no edge, link or backlink at all. A `@rookery/people` package would give people a kind, and give relations between people (and between people and institutions) a typed form. This is a design session with the operator, not code.

## Solution

A recorded design for `@rookery/people`: the `person` kind and its tags, how relations are written and stored, how they render on both ends (Chong's page says he knows Shriram, and Shriram's page shows it from the other side), how a grove query reaches them, and the open standard the kind exports to. Then implementation birds filed for the package and for any core change the relation design needs.

## Method

**What exists, as of filing (recon 2026-12-28):**

- **References are body-only.** `_outbound` in `packages/core/src/links.typ` walks a note's body for `ref`, `link` to a label, `#window` and `#hyperlink`; it never reads tags. Backlinks are the inverse of those recorded links (`packages/core/.marrow.typ`, the "backlinks" NOTE).
- **Tag values are opaque.** `_norm-tags` in `packages/core/src/pure.typ` passes a dictionary through unchanged, so a label-valued tag is stored as a label and rendered as nothing in particular.
- **Core already has two typed edges, as a fixed pair.** `from:` (lineage) and `descends:` (ordering) on `#idea` take labels, are stored on the record, and have inverse maps in `.marrow.typ` that show on the target as Parents/Children and Ancestors/Descendants. They are the precedent for named edges with an inverse, but not extensible.
- **Events already takes people.** `meeting(with: ..)` in `packages/events/src/meeting.typ` turns each name into `ref(label("idea:" + ..))` in the derived title and body (`_refs`), so a meeting does make edges to its people, and stores the names as plain strings in the event's `who` tag.
- **Package template.** `packages/events` is the pure-Typst model: `typst.toml` with `[tool.rookery.requires] core`, `schema.json` with `x-rookery.kinds`, `src/kind.typ` (`kind(_SCHEMA, "event", standard: ..)`), `src/lib.typ`, assert fixtures under `test/`, a `Justfile` whose `test` compiles them. A new package is also added by hand to `packages/readme.md`, `CLAUDE.md` (dependency block and both pure-Typst package lists) and `.tangled/workflows/check.yml` (one test step per package); `just validate-schemas`, `just check-versions` and the root `just build` find it on their own.

**Settled (operator, 2026-12-28):**

- **`knows` is symmetric.** Written once, on either person, it shows on both ends as "knows". There is no "known by", and writing it on both sides is one relation, not two.
- **No affiliation relation.** A person's institution stays an ordinary reference in the body (`at @idea:harvard`); the package declares no tag or edge for it.
- **A relation doesn't fix the type of idea at its other end.** `knows` may point at any idea, not only a `person`, and the same goes for events: `meeting(with: ..)` keeps naming any idea, so `@rookery/events` does not depend on `@rookery/people` and creates no person-specific edges.

**Options for relations:**

1. **The package renders refs.** `person(<chong-stephen>, knows: <idea:krishnamurthi-shriram>)` stores the names in a namespaced tag (`person-knows`) and renders a relations block of `ref`s, as `meeting` does. Works on today's core; the edges are real but untyped, so Shriram's page shows a plain backlink rather than "knows", which falls short of the settled symmetry.
2. **Core gains typed edges.** Generalise `from:`/`descends:` into named relations on `#idea` (a kind on each edge, with an inverse name for display), which `people` then declares (`knows`, `affiliated`). Backlinks group by relation. Symmetry fits here as a property of the edge kind: a symmetric kind is its own inverse, and the two directions are deduplicated. This is what grove's open question on edge kinds asks for (`grove#grove-the-idea-type-grove-defines-d5c8d4e0`, decision 8: whether an edge carries a kind, and whether edges are stored data or derived from the body).
3. **Label-valued tags become edges.** Core's `_outbound` also reads label values in tags, with the tag key as the edge's kind. One mechanism for every package, but it blurs grove's line between tags (data on a node) and references (edges), and makes a tag edit an edge edit for boundary policies.

**Open decisions:**

1. **Relation mechanism.** One of the options above. Decide together with grove's edge-kind decision, since 2 and 3 are answers to it.
2. **Which relations.** `knows` is the only one settled. Decide whether the package fixes the list or lets a site declare its own, and so whether a package holding one relation is worth having, or whether `knows` belongs in core beside a general relation mechanism.
3. **The standard.** JSContact (RFC 9553, the JSON successor to vCard) is the natural `standard:` export, as JSCalendar is for todos and events. Its `relatedTo` field carries vCard's relation types (`acquaintance`, `colleague`, `friend`, …), which could name the relations in 2. The exact JSContact shape was not checked against the RFC.
4. **Fields.** What a person carries as tags beyond `person`: a homepage, an affiliation, contact details. Contact details are personal data, and a person's page is the obvious first use of a `private` grove; decide whether the package marks such fields for boundary policies or leaves that to the site.
5. **Kinds.** Grove's kinds bird (`grove#grove-does-the-idea-model-need-kind-3ffbafd6`) asks whether `kind` survives. If it goes, `person` is a tag with a schema attached, and this package is the first one designed that way.

**Not in scope:** migrating waterline's `person` onto the package (waterline's own bird, once this lands); boundary-policy enforcement itself.

**Done when:** the design is recorded here; implementation birds are filed for the package (layout as above) and, under option 2 or 3, for core; and grove's idea-type bird is edited if its edge-kind decision is settled here.