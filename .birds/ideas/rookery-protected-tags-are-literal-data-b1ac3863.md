---
id: rookery-protected-tags-are-literal-data-b1ac3863
short-id: b1
title: Protected tags are literal data
created-at: 2026-12-28T11:13:02+01:00
priority: 3
labels:
- feat-groves
- human
deps: []
closed: true
closed-at: 2026-12-29T18:07:01+01:00
---
Birds is to check tag edits against grove membership (a role names a grove, and changing an idea's membership in a protected grove needs that grove's role). It reads tags with its own parsers, not by evaluating Typst. Birds' rookery format (`crates/ideas/src/format/rookery.rs` in the birds repo) reads a `#todo(..)` call's `tags:` argument syntactically, as a tuple of strings. A Typst build can see tags that parser never does:

- a constructor that mints through another adds tags of its own (`#cfp` mints through `todo(..)` and carries `cfp-*` tags; every kind constructor adds its kind's tag);
- `idea.with(tags: ..)` or another `.with` default supplies tags the call site doesn't show;
- a computed argument (`tags: my-tags`, a spread, a conditional) has no static value at all.

If a build puts an idea in `private` and birds doesn't, the two disagree about who may see and edit it, and birds' edit check can be dodged by routing a protected tag through a constructor. The build and the edit check have to agree on membership, at least for protected groves.

Grove states the requirement this enforces, that membership be computable from data every implementation reads the same way (`grove#grove-the-idea-type-grove-defines-d5c8d4e0`, open decision 9); this bird is how rookery meets it in Typst.

## Solution

A recorded decision, settled with the operator, on how protected tags stay statically readable. The proposal:

- **Protected tags are authored literally.** A tag whose grove is marked as a role (`"role": true` in `groves.json`) must appear as a literal key in the idea's own call, in a form birds' parsers read (a string in the `tags:` tuple, or a literal dictionary entry for valued tags).
- **Core panics if a constructor or a `.with` default adds a protected tag.** It can tell, since core's `#idea` sees the final tag set and the declaration (through `sys.inputs`), but it can't see the call's source text. So the check needs either a marker on tags as authored, or a rule that constructors may only add tags from a declared set (their kind's namespace) that no role may name.
- **Birds fails closed.** An idea whose tags can't be read statically is treated as visible to the role `rookery` only, and every edit to it needs `rookery`.

## Method

**Where.** Core's `#idea` in `packages/core/src/idea.typ` (where the membership gate goes, per `rookery-grove-membership-and-role-gate-0bbf83b4`); kind constructors across `packages/*/src/` that call `idea(..)` or `todo(..)`; birds' rookery format parser.

**Open decisions:**

1. How core distinguishes authored tags from constructor-added ones: a separate argument constructors use (`added-tags:`), an authored-tag marker, or a rule that kind namespaces (`todo-*`, `cfp-*`, `course-*`) are never protected and constructors may add only those.
2. Whether valued protected tags (`visibility: "public"`, if the missing-values bird `grove#grove-grove-s-missing-values-and-negation-in-8160befe` adopts mandatory classification tags) must be literal values too. That needs birds' rookery parser to read a literal dictionary, which it doesn't today.
3. Whether non-rookery formats (Markdown front matter `labels:`, Typst `#let birds-…`) map labels to tags one to one, so a protected grove means the same thing for a Markdown bird.

**Context.** Rookery's guarantee is boundaries inside its build artifacts; birds' is boundaries at edit time. This bird is where the two meet, and the birds-side design is `birds-rs-roles-and-the-grove-edit-rule-fa697b03` in the birds repo.

**Done when:** the decision is recorded, and the membership-gate bird (core panic) and birds' `AuthorizedBackend` bird (fail closed) are edited to match.

## Decision

Settled with the operator, 2026-12-29:

1. **A constructor adding a protected tag panics, by default.** Core checks the constructor channel `#idea` already has (`tag:` and `base-tags:`) against the protected keys in the declaration. There are no exceptions yet. Two possible later escape hatches: an argument such as `grove-tags:`, or a per-tag exception in the grove declaration that lets constructors add that tag. A project wrapper that passes a protected tag through plain `tags:` (`#let secret(..args) = todo(tags: ("private",), ..args)`) looks authored to core. Birds' fail-closed rule covers it. Recorded in `rookery-grove-membership-and-role-gate-0bbf83b4`, step 4a.
2. **Protected groves may test a tag's value.** A grove with no `query` matches the tag of its own name. A `query` replaces that match completely (`private: {"query": "visibility == \"private\""}` no longer matches the tag `private`; `{"query": "\"private\" in tags"}` would restate it). So a protected grove's keys are the tag keys its query reads. Birds has to read those values to agree with the build: a valued tag that a protected grove reads must be a literal dictionary entry, birds' rookery parser learns literal dictionaries, and a computed value fails closed.
3. **Labels map to tags one to one.** A label is a tag without a value, so `labels: [private]` in a Markdown bird is the tag `private`. Birds will eventually replace labels with tags.
