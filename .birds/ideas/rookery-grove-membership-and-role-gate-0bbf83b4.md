---
id: rookery-grove-membership-and-role-gate-0bbf83b4
short-id: 0bb
title: Grove membership and build gate
created-at: 2026-12-27T17:39:41+01:00
priority: 3
labels:
- feat-groves
deps:
- blocked-by:grove#grove-grove-namespace-and-declaration-ddba9c90
- blocked-by:rookery-grove-handlers-and-levels-35b2630b
- blocked-by:grove#grove-typed-tags-and-the-lean-model-849c3c3f
- blocked-by:grove#grove-does-the-idea-model-need-kind-3ffbafd6
- blocked-by:rookery-grove-leftovers-federation-audit-f631b453
- blocked-by:rookery-tag-query-grammar-moves-into-core-3f459f81
- blocked-by:rookery-protected-tags-are-literal-data-b1ac3863
closed: false
---
**Before flying:** this bird was filed before the groves design birds (labelled `feat-groves` and `human`) were settled. Those birds may change details here. If any of them recorded a decision that contradicts this text, the recorded decision wins. Report the contradiction rather than guessing.

Replace named silos with grove membership and the build-grove absence gate in `@rookery/core`. A build receives the grove declaration as JSON in `--input rookery-groves=<json>` and the name of one grove in `--input rookery-build-scope=<name>`. Every idea outside that grove is absent, using the same context-free gate silos use today. There are no roles: a build that needs a different set of ideas defines a grove for it. Silos are removed outright.

Touches: packages/core/src/base.typ, packages/core/src/idea.typ, packages/core/src/groves.typ, packages/core/src/lib.typ, packages/core/test/groves.typ, packages/core/test/silos.typ, packages/core/test/panic-silos-unmatched.typ, packages/core/test/panic-silos-unbound.typ, packages/core/test/panics.sh, packages/core/Justfile

## Sites (as of filing)

- `rg -n '#let _silo-excluded\(silos, tag-keys, kinds, who\)' packages/core/src`: one hit, `base.typ:150`. This is the function to delete; its validation style (asserts with `@rookery/core:`-prefixed messages) is the model for the new code.
- `rg -n '#let _input-tags\(key\)' packages/core/src`: `base.typ:103`, reads a comma/space list from `sys.inputs`.
- `rg -n '_silo-excluded\(silos, tags.keys\(\)' packages/core/src`: one hit, `idea.typ:226`, in `#idea`'s exclusion gate. `_excluded-ids.update(r =>` (line 240) records an excluded id.
- `rg -n '#let idea\(level: 1, title: none' packages/core/src`: `idea.typ:72`. The signature carries `silos: none`, which is removed.
- Tests: `packages/core/test/silos.typ`, `test/panic-silos-unmatched.typ`, `test/panic-silos-unbound.typ`, the two `expect_panic test/panic-silos-` lines in `test/panics.sh` (22–23), and `--input rookery-silo=public test/silos.typ` in `packages/core/Justfile:37`.

## Input format

`rookery-groves` is the project's `groves.json` declaration (declaration-format bird). For this bird only each grove's `query` is read; policies are ignored here. An entry with no `query` attaches policies to a tag's grove and defines nothing:

```json
{"groves": {"private":    {"in": [{"query": "team", "allow": ["id", "title"]}, {"query": "true", "allow": [], "handler": "strip"}]},
            "accessible": {"query": "public and open"},
            "shown":      {"query": "not private"},
            "reader":     {"query": "accessible or shown"}}}
```

Each `query` is a grove query, shown here as text for brevity; in the declaration it takes whatever form the grove query language bird settled (a JSON tree, or text core parses). Evaluate it with core's grove evaluator, added by the move-into-core bird.

## Steps

1. Add `packages/core/src/groves.typ` with context-free functions:
   - `_groves-decl()`: reads `sys.inputs.at("rookery-groves", default: none)`, parses it with `json(bytes(..))` when it's a string (accept a dictionary as is, since rheo injects structured values), validates its shape, and returns `none` when absent.
   - `_grove-members(decl, tag-keys)`: the set of grove names an idea is in, given its tag keys. Every tag key is a grove of the same name (a valued tag contributes its key), `rookery` contains every idea, and a defined grove (an entry with a `query`) matches when its query evaluates true over the tag keys *and* the already-resolved grove names (queries mix tags and groves). Resolve definitions in dependency order and panic on a cycle.
   - `_build-admits(decl, groves)`: reads `sys.inputs.at("rookery-build-scope", default: none)`. With none, everything is admitted (the default build grove is `rookery`). Otherwise the input is a single grove name, defined or tag, and the idea is admitted when that name is in its groves. Panic if the input is not a single grove name (contains whitespace, parentheses, `.` or quotes): a build takes a grove name, never a raw query.
2. In `#idea` (`idea.typ`), replace the `_silo-excluded(..)` disjunct with `not _build-admits(decl, _grove-members(decl, tags.keys()))`, keeping the existing `exclude-tags` disjunct and the excluded branch unchanged. Read the declaration with no `#context`, as the comment above the gate requires.
3. Namespace: a name has one definition. In `#idea`, panic if an authored tag key is the name of a defined grove (`@rookery/core: groves: "accessible" is a defined grove and cannot be written as a tag`). In `_groves-decl()`, panic if a grove is named `rookery` or `page`, or defines a `query` that names itself.
4. Fail closed: if `rookery-build-scope` is set but `rookery-groves` is absent, panic (`@rookery/core: rookery-build-scope is set but no rookery-groves declaration was passed`), even when the name is a plain tag. Requiring the declaration keeps the two inputs paired, so a build that forgot one fails instead of silently ignoring the policies.
4a. Protected tags come only from the call. A grove with `"role": true` is protected; its *protected keys* are its own name when it has no `query` (a tag grove), or every tag key its `query` reads when it has one (a `query` replaces matching the grove's name entirely). In `#idea`, panic when `tag:` or `base-tags:` (the constructor channel, merged at `_merge-base-tags(tag, _merge-base-tags(base-tags, tags))`) names a protected key: `@rookery/core: groves: "private" is protected and must be written in the idea's own tags:, not added by a constructor`. There is no exception mechanism yet. Some constructors fold their own tags into `tags:` instead of `tag:`/`base-tags:` (check `todo-tags` in `packages/todos/src/tags.typ` and `timeline-tags`); core can't see those, so list them in your report rather than rerouting them. Add a panic test for a `base-tags:` protected key.
5. Delete `_silo-excluded`, the `silos:` parameter of `#idea`, the silo tests and their `panics.sh` lines, and the `rookery-silo` line in the core `Justfile`. Add `packages/core/test/groves.typ` (unit asserts on `_grove-members` and `_build-admits`, including a valued tag's key, plus an absent/present idea pair like `silos.typ` has), compiled from the Justfile with `--input rookery-groves='<json>' --input rookery-build-scope=reader`. Add panic tests for: a cycle, a build input that is a query (`public or open`), a build grove without a declaration, an authored tag naming a defined grove, and a grove named `rookery`.
6. Bump core's minor (`just bump core --minor`); this is breaking.

## Not to do

- Don't implement boundary policies, grants, handlers or `rookery.with(groves:)`. Those are later birds. Accept and ignore `in` and `out` keys on grove entries.
- Don't edit `examples/rfd`, the readme or the site reference. The migration bird does that, and `examples/rfd` will fail to build until it lands; that's expected.
- Don't remove `exclude-tags` or `--input rookery-exclude=`/`rookery-include=`; they stay.

## VERIFY

- `cd packages/core && just test` passes, with the groves test and panic cases.
- `rg -n 'silo' packages/core/src packages/core/test packages/core/Justfile` prints nothing.
- `just check-versions` passes.


## Groves: design settled so far

Groves replace silos in `@rookery/core`. A silo split ideas into mutually exclusive named
groups (first match by tag or kind, else a fallback), and a build admitted some of them with
`--input rookery-silo=<names>`. Every admitted silo could reference every other one freely,
and one global `--input rookery-boundary=strip|error` decided what a reference to an excluded
idea did. Groves are a more powerful abstraction: they decide which ideas exist in a build and
how ideas may reference one another, not just which mutually exclusive sets exist. These
decisions were settled with the operator in design sessions (2026-12-27, revised 2026-12-28):

**The reference graph**
- A rookery is a directed graph. Its nodes are ideas plus the reference sites that are not
  ideas: vertebra prose, the global search modal, the `/ideas/` index pages and feeds. Its
  edges are references: `u → v` means `u` references `v` (`#hyperlink`, markup `@idea:x`,
  `#idea-href`, `#window`, `#idea-body`).
- Listings are edges too. A `#window(tagged: ..)` or panel has an edge to each match, an
  outline to each entry, and the search index, `/ideas/` index and feeds (all `page` nodes)
  to each row they list. A backlink shown on `T` to `S` is the edge `T → S`, because `T`
  displays `S`; it is the reverse of the reference `S → T` it was harvested from.
- Content flows against an edge: when `u` transcludes `v`, `v`'s body appears in `u`.
  Transclusion chains, so content travels along paths, not just single edges.

**Groves are derived tags**
- A grove is a set of nodes. Groves and tags share one namespace, and a name has exactly one
  definition:
  - every tag key defines the grove of the same name, holding the ideas that carry that key.
    A valued tag `deadline=2026-03-01` puts its idea in the grove `deadline`;
  - a *defined* grove is a derived tag: a named strict-mode query over tags and other groves,
    e.g. `accessible: "public and open"` (shorthand for `"public" in tags and "open" in
    tags`). A defined grove's name appears in an idea's `tags` like any tag, so other
    queries test it the same way (`accessible`). Definitions must be acyclic.
- Because a name has one definition, authoring a defined grove's name as a tag
  (`tags: ("accessible",)` when `accessible` is defined) is a build error. An author cannot
  put an idea into a grove its query excludes and so slip past that grove's boundary.
- **`rookery`** is the reserved grove of all ideas. Defining `G` also gives the complement
  `!G`; both are subsets of `rookery`. Treating a whole rookery as a grove matters because
  groves are meant to become the unit of *federation* between rookeries.
- **`page`** is the reserved grove of the nodes that are not ideas. It is **not** a subset of
  `rookery`, so `rookery` stays "all ideas".
- Groves can be shown alongside an idea's tags (a UX option), with a small visual difference
  between authored tags and defined groves. In the example, an idea tagged `public` and `open`
  shows the grove `accessible` (`public and open`) next to them.
- Kinds are, in the operator's view, just tags. A kind's tag already defines the grove of that
  kind's ideas. Whether core needs `kind` at all is a separate design bird.

**Builds: there are no roles**
- There is no separate notion of a role. A build names **one grove**,
  `--input rookery-build-scope=<name>`, and the default is `rookery` (everything). When no existing
  grove describes what a build should contain, define one that does (e.g.
  `reader: "accessible or shown"`) and build that. A build takes a grove name, never a raw query.
- **Ideas outside the build's grove must not exist in the build**: no card, label, registry
  entry, minted page, `ideas()` row, search row, feed item or backlink. In graph terms the
  build is the subgraph induced by the build's grove plus `page`. That is exactly the absence
  silos achieve today, and it relies on the same constraint: `#idea` decides without
  `#context`, from `sys.inputs` plus plain arguments, because four sites walk the idea marker
  as raw content before the page renders (`_flatten` in `transclusion.typ`, `_outbound` in
  `links.typ`, `_footnotes` in `pure.typ`, `_ideas-outline-data` in `outline.typ`).
- `ideas()` with no arguments returns every idea present in the build (absent ideas don't
  exist, so it cannot get around the build's grove).

**Boundaries and policies**
- Each grove `G` cuts the graph in two: `G` and everything else. Groves overlap (an idea
  tagged `public` and `open` is in `public`, `open`, `accessible` and `rookery`), so the set
  of groves is not a partition of the graph; each grove is a partition of it into two. An
  edge `u → v` crosses `G`'s boundary **inward** when `v ∈ G` and `u ∉ G`, and **outward**
  when `u ∈ G` and `v ∉ G`. Edges wholly inside or wholly outside `G` are not `G`'s concern.
- A grove may declare a set of **ingoing** and a set of **outgoing** policies. Each policy is a
  grove **query** over the edge's far end (the source for an ingoing edge, the target for an
  outgoing one), a **grant** (the far end's fields that may cross) and a **handler**, e.g.
  `private: (in: ((query: "team", allow: ("id", "title")), (query: "true", allow: (), handler: "strip")))`.
  This replaces pairwise, bidirectional relations between groves: a policy is owned by the
  grove whose boundary it guards, and its query names the groves on the other side.
- **Within one grove**, an edge crossing its boundary receives the **union** of the grants of
  that direction's policies whose query matches the far end, so policies grant. **Across
  groves**, the boundaries an edge crosses compose by **intersection** (below), so one
  grove's grant can never override another grove's protection. Near-end refinement (e.g.
  drafts inside `private`) is a narrower defined grove (`private-draft: "private and draft"`)
  with policies of its own.
- Because content flows against edges, the ingoing policies are the protective ones: they
  bound what of `G` can be shown outside `G`. Every path from outside `G` to inside it
  crosses `G`'s boundary inward at least once, so ingoing policies also bound chained
  transclusion. Outgoing policies bound what `G`'s members may reference outside it.
- Tag-derived groves carry policies exactly as defined ones do: a declaration can attach
  policies to the tag grove `private` without redefining it.
- **A policy grants a set of the far end's fields** (settled 2026-12-28): the fields of
  grove's idea type that may cross the edge, e.g. `team` may receive the `id` and `title` of
  a `private` idea. Grove defines the grant, so it means the same in every implementation;
  an implementation renders the best it can from the granted fields and never uses one
  outside them (rookery: a `#window` granted only `id` and `title` renders as a link with the
  title). An empty grant forbids the edge and sends it to the policy's **handler**.
- A **handler** decides what an edge with an empty grant produces: a build error, stripping the link
  (keeping its text), or a transform (e.g. render `PRIVATE`). There is no separate
  "existence" grant: a stub showing that an idea is there is a handler choice. Handlers get
  the target's grove names and tags, so a policy can choose to reveal them in a redaction.
  Only basic built-in handlers are needed at first.
- Listing edges (tagged windows, panels, outlines, backlinks, search, index pages, feeds)
  **degrade by grant** for each match too, and drop the match under an empty grant, rather
  than sending it to the handler.
- **Default: ideas connect freely.** A grove with no policy has no opinion, and an edge that
  crosses no policy-bearing boundary receives every field.
- **Policy sets are exhaustive.** A grove that declares policies in a direction must include a
  policy whose query is `true`, so no far end is ever unmatched and every default is written
  down. `true` matches every far end, nodes that aren't ideas included, and joins the union
  like any other policy: it is the grant every far end receives. Every policy with an empty
  grant names its handler.
- One edge can cross several boundaries (inward into some groves, outward from others). Each
  crossed grove grants the **union** of its matching policies' fields, and those compose by
  **intersection** across groves, so one grove's grant never overrides another grove's
  protection. An edge whose intersection is empty goes to a handler; which policy's handler,
  and when two handlers conflict, is open in grove's policy bird. Implementations check each
  actual edge, and the declaration is checked statically.
- Markup `@idea:x` references are intercepted by core with a `show ref` rule and follow the
  same grants and handlers. A markup reference to an idea the *build* made absent still fails
  with Typst's own missing-label error, which no package can intercept.

**Declaration and its route into core**
- Groves, their policies and their handlers are declared in one project declaration whose
  canonical form is **JSON** (`groves.json`), validated by a JSON Schema core ships. Grove
  queries inside it are grove's JSON syntax trees (below). Policies can therefore be stored
  on disk and sent over the wire. A project may author the declaration in Typst instead
  (`groves.typ`), whose only job is to produce the same JSON.
- Membership must reach `#idea` without `#context`, but `rookery.with(..)` settings are only
  readable in context, and a package cannot read a project's files. So the data reaches core
  by two routes that core checks against each other:
  1. rheo, pointed at `groves.json` from `rheo.toml`, injects it into `sys.inputs` as
     `rookery-groves` (as it already injects `rheo-context`). A plain `typst` build passes
     the file's contents as `--input rookery-groves=<json>`. (A `groves.typ` declaration
     is exported with `typst eval 'query(<rookery-groves>).first().value' --in groves.typ`;
     `typst query` is deprecated as of Typst 0.15.)
  2. The project passes the same declaration (`json("groves.json")`, or its `groves.typ`
     module) to `rookery.with(groves: ..)`, together with any custom handler functions,
     which JSON cannot hold. Core panics if the data there differs from the `sys.inputs` copy.
- The build input carries the data, not files, because a build input can't be forgotten by a
  constructor and no file can override it. That is why it was chosen over binding groves on
  `idea.with(..)` (which silos used).

**Grove, the query language**
- The query language over idea metadata is **grove** (in full, the grove query language): a
  query is a test each idea passes or fails, so it picks out a set of ideas, which is a grove,
  and the language's existence is what produces groves. A query reads the idea's fields
  (`"team" in tags`), and a defined grove is a named query. It is specified in its own design bird. Why grove takes this shape rather than SQL,
  CEL, Datalog or the DEVONthink-style syntax search had is recorded in grove's `docs/grove.md`.
- **Grove defines the idea type** that rookery and birds implement: a query reaches `id`,
  `title`, `created`, `body` and `tags` as its first layer, with typed tag values beneath
  `tags`, and nothing in the type assumes the body is Typst. Birds' `labels` become `tags`.
  The type is designed in its own bird (`grove#grove-the-idea-type-grove-defines-d5c8d4e0`).
- **Text syntax is a subset of Typst's expression syntax.** Every grove query is a valid Typst
  boolean expression over the idea's fields (`id`, `title`, `created`, `body`, `tags`), and
  every path starts at the idea: `"team" in tags`, `"team" in tags and "contractor" not in
  tags`, `tags.a.date > datetime(year: 2025, month: 11, day: 8)`,
  `tags.todo.state in ("open", "blocked")`, `tags.meeting.with == <idea:osei>`,
  `tags == (:)` (no tags), `true` (every far end). **Shorthand:** a bare name that isn't one
  of the idea's fields desugars to a tag, so `team` is `"team" in tags`, `todo.state` is
  `tags.todo.state`, and `team and not contractor` is the short form of the second example.
  The field names win in shorthand; a tag called `title` is still reachable as
  `"title" in tags`, so no tag key is forbidden. Literals are
  Typst's own constructors, which are exactly what Typst's `repr` prints, so Typst generates
  grove's canonical literal text. Values follow Typst's type system (comparing a date with a
  datetime is an error, as in Typst). In Typst source a query is written as a raw block,
  e.g. `` grove(`team and not contractor`) ``, so it needs no escaping, and computed values
  are passed as parameters that `grove(..)` substitutes with `repr`.
- **Grove semantics depart from Typst evaluation in two rules:** `==`, `in` and the orderings
  are false on a missing value rather than an error, while `!=` and `not in` are shorthand
  for `not (==)` and `not (in)`, so true on one (`tags.todo.state != "done"` matches an idea
  without `todo`; `"todo" in tags and tags.todo.state != "done"` does not); and `not` is set
  complement, so `not q` is exactly the complement of `q`. This is two-valued logic,
  deliberately unlike SQL's `NULL`.
- **Grove has a JSON form**, its syntax tree, which round-trips exactly with the text and is
  validated by a JSON Schema grove ships (its exact nodes are open), e.g. `"team" in tags` as
  `{"in": {"value": "team", "path": ["tags"]}}`, and a literal
  carries its Typst constructor's named fields, e.g.
  `{"datetime": {"year": 2025, "month": 11, "day": 8}}`. JSON is the wire, disk and
  declaration form; the Typst-subset text is the authoring form.
- Grove is strict: a malformed query is an error. `@rookery/search` keeps its lenient,
  terse reader-facing bar (`(!a)&b`, `field:` atoms, bare scoring words, prefix matching),
  which compiles into grove's JSON form rather than being a second grammar.
- **How grove is implemented is open** (its own design bird). The leading architecture is
  one WebAssembly evaluator serving both core (as a Typst plugin, callable from `#idea`
  without `#context`) and search in the browser, with the JSON tree as its interface.
  Candidate implementation languages are Lean (compiled to wasm), or Rust verified against a
  Lean specification with Aeneas or Verus; the fallback is Typst and JS twins pinned by
  generated fixtures, as `tagquery.typ`/`tagquery.js` are pinned by `just parity` today.

**Lean**
- Lean is never required to *build* a rookery (PDF, HTML or EPUB), but it is a significant
  part of rookery's own CI. Rookery as Typst plus Lean is appealing, not mandatory.
- The reason for Lean is modelling: core and each package define their idea/tag types in
  Lean, **typed from the start** (keys with typed values following Typst's types), so the
  interactions between packages and groves can be reasoned about and proved over the
  reference graph (e.g. disjointness, that an ingoing policy bounds every path into its
  grove, no handler conflicts).
- Lean can generate declarations (`groves.json`) and each package's tag schema export. Core
  checks every idea's tags against the exported schemas at build time, with no Lean involved.
- Whether Lean also *implements* grove, or specifies a grove implemented elsewhere and
  checked against it (by fixtures, or by Aeneas/Verus proofs), is the open implementation
  question above.

**Migration**
- Silos (`idea.with(silos: ..)`, `--input rookery-silo=`) are removed outright in a breaking
  minor bump of core. The only consumer, `examples/rfd` (and its `check-silos.sh`), moves to
  a `groves.json` declaration and builds a `public` grove. `docs/partitions.md` is the older design that
  silos superseded.