---
id: rookery-grove-s-missing-values-and-negation-in-30b0ebfc
short-id: '30'
title: Grove's missing values and negation in grants
created-at: 2026-12-28T11:09:24+01:00
priority: 4
labels:
- feat-groves
- human
deps: []
closed: false
---
Grove's three semantic rules (a bare name tests that a tag exists, a comparison on a missing value is false, `not` is set complement) make `not G` exactly the complement of `G`, but they leave two traps that matter once a query decides who can see or edit something. First, comparisons stop being each other's negations: on an idea without `a`, `a.state != "done"` is false (a comparison on a missing value) while `not (a.state == "done")` is true (complement). The same split separates `<` from `not >=` and `x not in L` from `not (x in L)`, so a refactor that looks like De Morgan changes who a policy covers. This is SQL's `NULL` problem moved rather than removed. Second, negation fails open: a grant written `team and not contractor`, or a defined grove `shown: "not private"`, admits every idea someone *forgot* to tag, and if open decision 5 of the query-language bird settles "a type mismatch is false", a string where a date belongs makes `not a.date > d` true.

Groves are now also meant to back roles in birds (a role names exactly one grove, and holding it gates tag edits through the `bd` CLI), so these rules decide access for agents as well as what a build contains. They should be settled before the denotation is written down.

## Solution

A recorded decision, folded into the grove query language bird's specification, on:

- whether `!=`, `not in`, and the orderings are *comparisons* (false on a missing value) or sugar for `not (..)` (true on a missing value), stated as one rule a Typst author can remember, with the De Morgan pairs that do and don't hold listed in the spec;
- whether queries in security positions (defined groves, boundary policy queries, and the grove a role names) are restricted, and how;
- what a type mismatch evaluates to, given the answer above.

## Method

**Where this bites.** Defined groves in `groves.json`, every boundary policy's `query` (the far end of an edge, which an author can influence by tagging their own idea), and the role groves birds will check tag edits against. Search's lenient bar compiles into the same tree, but a search miss is harmless; a grant miss isn't.

**Options for comparisons on missing values:**

1. *All comparisons are false on a missing value*, including `!=` and `not in` (the current reading of rule 2). Simple to state, but `!=` and `not ==` differ, and a linter has to warn about it.
2. *`!=` and `not in` are defined as `not (==)` and `not (in)`.* De Morgan holds for those two, and the orderings stay comparisons. `a.state != "done"` then includes ideas without `a`, which is fail-open.
3. *A comparison on a path that may be missing is a type error* unless guarded (`a and a.state != "done"`), using typed tags to know which paths may be missing. Strictest; needs the typed-tags bird's answer on optional keys.

**Options for negation in security positions:**

1. *No restriction*, plus an audit that lists, for each grant, which ideas it admits only because a tag is absent.
2. *Grants must be monotone* (no `not`, no `!=`, no `not in` in a policy query or a role's grove); exclusion is expressed by a protective policy on the excluded grove instead.
3. *Mandatory classification tags*: the declaration names tag keys every idea must carry (e.g. a typed `visibility` with an enum value), the build and `bd` reject an idea without one, and grants are written `visibility == "public"` rather than `not private`. Negation stays legal, because absence can no longer happen for those keys.

These combine: option 3 for classification plus an audit is a plausible answer.

**Co-design.** The typed-tags bird (`1db`) decides whether tag types declare optional keys and enums; this bird decides what grove does with them. Typst itself makes a date/datetime comparison an error, which grove adopts, so "mismatch is false" would be a departure from Typst, not the default.

**Not in scope:** the edit rules for roles (birds' own design), syntax.

**Done when:** the decision is recorded here, the grove query language bird's denotation and open decision 5 are edited to match, and any lint or audit it calls for is filed as a bird.