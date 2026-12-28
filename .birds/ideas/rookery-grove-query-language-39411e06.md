---
id: rookery-grove-query-language-39411e06
short-id: '394'
title: Grove query language
created-at: 2026-12-28T10:15:21+01:00
priority: 4
labels:
- feat-groves
- human
deps:
- blocked-by:rookery-grove-handlers-and-levels-35b2630b
closed: false
---
The query language rookery uses over tags is **the grove query language**: a query picks out a set of nodes, and a set of nodes is a grove, so the language's existence is what produces groves. Its atoms are grove names (every tag key is one), a defined grove is a named query, and every boundary policy carries a query over the far end of an edge (see the boundary-policy design bird), where queries carry security weight. Today the language exists only as an implementation, the "tag-query grammar" in `@rookery/search`, described by the comments in its parser and pinned to a JS twin by fixtures. It needs a rigorous model of its own before it moves into core and before Lean formalizes it. This is a design session with the operator, not code, and it follows the boundary-policy design bird.

## Solution

A recorded specification of the grove query language: an abstract syntax, a concrete grammar (EBNF), a denotation (each query to a set of nodes, given grove membership), the strict-mode rules, valued-tag comparisons, and which of today's surface features belong to the language versus to search. Written so that the Lean model can transcribe the denotation directly, and so that the Typst and JS evaluators can be checked against it by fixtures.

## Method

**What exists today.** `packages/search/src/tagquery.typ` (parser and RPN evaluator, shunting-yard, header comment lists the syntax) and `packages/search/src/tagquery.js`, pinned case for case by `packages/search/test/parity.mjs`. Its features: `&` binds tighter than `|`, `!` tightest and right-associative, `()` groups; an unescaped space is an implicit `&`; `AND`/`OR`/`NOT` spell the operators, case-insensitive; a `-` opening a fresh atom spells `!`; `\` escapes; atoms and tags are folded so `-`/`_`/space agree; atoms prefix-match; the escape set `( ) | & ! \` is frozen; `field:value` atoms and bare scoring words are search's (Lucene-style MUST/FILTER/SHOULD roles).

**Open decisions:**

1. **Denotation.** Fix the semantics as sets: `⟦g⟧ = members(g)` for a grove name, `⟦!q⟧ = U \ ⟦q⟧`, `⟦a&b⟧ = ⟦a⟧ ∩ ⟦b⟧`, `⟦a|b⟧ = ⟦a⟧ ∪ ⟦b⟧`. Decide the universe `U`: all ideas (`rookery`, so `!private` never matches a `page` node, as the namespace design bird leans) or all nodes. This matters because policy queries are evaluated over an edge's far end, which can be a `page` node. Decide whether `true`/`false` literals exist or `rookery|page` is the idiom.
2. **Defined groves inside the language.** A defined grove's name is an atom whose denotation is its query's. State the acyclicity requirement as part of the semantics (definitions form a DAG; evaluation is by substitution or in dependency order) and whether a grove may reference `page` or `rookery`.
3. **Valued-tag comparisons** (moved here from the typed-tags bird). A bare key is settled: it is the key's grove. Comparisons need syntax and semantics over the value types the typed-tags bird defines: candidates are `deadline=2026-*` (adds `=` to the frozen escape set, a breaking change for search, where `=` is literal today), `deadline:2026-*` (collides with search's `field:value`), or typed comparisons (`deadline < 2027-01-01`, `state ∈ {published, committed}`). A comparison is an atom whose denotation is the ideas whose value satisfies it; an idea without the key never satisfies it. Decide how strict mode treats a comparison against the wrong type.
4. **Language versus surface.** Which of today's features are the grove query language and which are search's reader-facing sugar: implicit `&` by space, the `AND`/`OR`/`NOT` words, `-` as negation, folding, prefix matching (strict mode settled: exact unless `*`), `field:` atoms, bare scoring words. A clean answer is a small core language (atoms, comparisons, `! & | ()`, `*`) that search extends, with search's lenient parser desugaring into it.
5. **Strict mode as a total spec.** List every input strict mode rejects (unclosed `(`, unmatched `)`, dangling operator, empty query, unknown comparison type, and whether an atom naming no known grove is an error or the empty set; note a tag no idea carries is indistinguishable from a typo).
6. **Names.** The language is the grove query language in prose. Decide whether code follows when it moves into core (`tagquery.typ`/`tagquery.js` to e.g. `grovequery.typ`/`grovequery.js`, `parse-query-strict` to `parse-grove-query`), and what search keeps exporting for compatibility.
7. **Reference semantics.** The Lean denotation is the reference; the Typst and JS evaluators must agree with it on generated fixtures. Decide the fixture shape (`(query, membership) → set`, or `(query, tags) → bool` per node) with the typed-tags bird.

**Co-design.** The typed-tags bird decides value types; this bird decides how queries compare them. They can be settled in one session.

**Not in scope:** policy shape (the boundary-policy design bird, which this bird follows), implementing the move into core (the move-into-core bird).

**Done when:** the specification is recorded here, and the move-into-core and Lean birds are edited to implement and formalize it.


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
    e.g. `accessible: "public&open"`. Definitions must be acyclic.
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
  shows the grove `accessible` (`public&open`) next to them.
- Kinds are, in the operator's view, just tags. A kind's tag already defines the grove of that
  kind's ideas. Whether core needs `kind` at all is a separate design bird.

**Builds: there are no roles**
- There is no separate notion of a role. A build names **one grove**,
  `--input rookery-grove=<name>`, and the default is `rookery` (everything). When no existing
  grove describes what a build should contain, define one that does (e.g.
  `reader: "accessible|shown"`) and build that. A build takes a grove name, never a raw query.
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
  outgoing one), a **level** and a **handler**, e.g.
  `private: (in: ((query: "team", level: "link"), (query: "page", level: "none", handler: "strip")))`.
  This replaces pairwise, bidirectional relations between groves: a policy is owned by the
  grove whose boundary it guards, and its query names the groves on the other side.
- **Within one grove**, an edge crossing its boundary is governed by the **least restrictive**
  of that direction's policies whose query matches the far end, so policies grant. **Across
  groves**, the boundaries an edge crosses compose by **most restrictive wins** (below), so one
  grove's grant can never override another grove's protection. Near-end refinement (e.g.
  drafts inside `private`) is a narrower defined grove (`private-draft: "private&draft"`)
  with policies of its own.
- Because content flows against edges, the ingoing policies are the protective ones: they
  bound what of `G` can be shown outside `G`. Every path from outside `G` to inside it
  crosses `G`'s boundary inward at least once, so ingoing policies also bound chained
  transclusion. Outgoing policies bound what `G`'s members may reference outside it.
- Tag-derived groves carry policies exactly as defined ones do: a declaration can attach
  policies to the tag grove `private` without redefining it.
- The levels, lowest to highest:
  - `none`: forbidden. The edge goes to the policy's **handler**.
  - `link`: `#hyperlink`, `@idea:x` and `#idea-href` with the title, plus backlinks.
  - `preview`: adds a `#window` showing the title and tags but not the body.
  - `full`: adds the full `#window`, `#idea-body` transclusion and outline entries.
  An edge that needs more than its level allows **degrades** to the highest level allowed (a
  window becomes a preview or a link). Only `none` calls the handler.
- A **handler** decides what a `none` edge produces: a build error, stripping the link
  (keeping its text), or a transform (e.g. render `PRIVATE`). There is no separate
  "existence" level: a stub showing that an idea is there is a handler choice. Handlers get
  the target's grove names and tags, so a policy can choose to reveal them in a redaction.
  Only basic built-in handlers are needed at first.
- Listing edges (tagged windows, panels, outlines, backlinks, search, index pages, feeds)
  **degrade per level** for each match too, and drop the match under `none`, rather than
  sending it to the handler.
- **Default: ideas connect freely.** A grove with no policy has no opinion, and an edge that
  crosses no policy-bearing boundary is `full`.
- One edge can cross several boundaries (inward into some groves, outward from others). Each
  crossed grove yields one level (its least restrictive matching policy), and those compose
  by **most restrictive wins**: the edge's level is the lowest of them, and its handler is
  the handler of the policy that set it. A
  **conflict** (a build error) arises only when policies tied at `none` name different
  handlers. Core checks each actual edge at build time and
  Lean checks the declaration statically, so a project that never runs Lean still fails at
  the first conflicting edge.
- Markup `@idea:x` references are intercepted by core with a `show ref` rule and follow the
  same levels and handlers. A markup reference to an idea the *build* made absent still fails
  with Typst's own missing-label error, which no package can intercept.

**Declaration and its route into core**
- Groves, their policies and their handlers are declared in one project file,
  **`groves.typ`**. It exposes the data parts (grove queries, policy levels, handler names) as
  `#metadata(..) <rookery-groves>`.
- Membership must reach `#idea` without `#context`, but `rookery.with(..)` settings are only
  readable in context, and a package cannot read a project's files. So the data reaches core
  by two routes that core checks against each other:
  1. rheo, pointed at `groves.typ` from `rheo.toml`, extracts the metadata and injects it into
     `sys.inputs` (as it already injects `rheo-context`). A plain `typst` build gets the same
     JSON from `typst query groves.typ "<rookery-groves>" --field value --one` and passes it
     as `--input rookery-groves=<json>`.
  2. The project imports `groves.typ` into `rookery.with(groves: ..)` for the handler
     functions. Core panics if the data there differs from the `sys.inputs` copy.
- The build input carries the data, not files, because a build input can't be forgotten by a
  constructor and no file can override it. That is why it was chosen over binding groves on
  `idea.with(..)` (which silos used).

**The grove query language**
- The query language over tags is **the grove query language**: a query picks out a set of
  nodes, which is a grove, so the language's existence is what produces groves. Its atoms
  are grove names (every tag key is one), and a defined grove is a named query. It is
  modelled rigorously (grammar, denotation, valued-tag comparisons) in its own design bird,
  after the policy shape is settled.
- The language moves from `@rookery/search` (`src/tagquery.typ` and its JS twin
  `src/tagquery.js`, pinned by `just parity`) into core. `search` stays as a set of
  interfaces over it, and its `field:` atoms and bare scoring words are a search extension,
  not part of the grove query language.
- Grove queries parse in a **strict mode**: a malformed query is a build error (search's
  lenient mode silently repairs `!(public|open`), and matching is exact unless `*` is written
  (search prefix-matches). Search keeps the lenient mode.
- Queries must match **valued tags**. A bare key matches any idea carrying that key (it is the
  key's grove); the syntax for comparing values is decided in the grove query language bird,
  over the value types the typed-tags bird defines.

**Lean**
- Lean is an optional, parallel language. It is **never required to build** a rookery (PDF,
  HTML or EPUB), but it is a significant part of rookery's own CI.
- Core and each package define their idea/tag types in Lean, **typed from the start**
  (keys with typed values: enums, dates, numbers, strings), so the interactions between
  packages and groves can be reasoned about and proved over the reference graph (e.g.
  disjointness, that an ingoing policy bounds every path into its grove, no handler
  conflicts).
- Lean **generates `groves.typ`** (basic handlers only at first) and each package's tag
  schema export. Core checks every idea's tags against the exported schemas at build time,
  with no Lean involved.
- Lean proves properties of the declaration, not of core's Typst evaluator, so generated
  parity fixtures pin the Typst query evaluator to the Lean semantics, the way `just parity`
  pins `tagquery.typ` to `tagquery.js`. No Typst-to-Lean toolchain is needed. The Lean
  semantics of the grove query language is the reference the Typst and JS evaluators match.

**Migration**
- Silos (`idea.with(silos: ..)`, `--input rookery-silo=`) are removed outright in a breaking
  minor bump of core. The only consumer, `examples/rfd` (and its `check-silos.sh`), moves to
  a `groves.typ` and builds a `public` grove. `docs/partitions.md` is the older design that
  silos superseded.