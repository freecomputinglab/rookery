---
id: rookery-grove-namespace-and-derived-tags-00f6a75d
short-id: '00'
title: Grove namespace and derived tags
created-at: 2026-12-27T17:39:35+01:00
priority: 4
labels:
- feat-groves
- human
deps: []
closed: false
---
Groves are derived tags. Every tag key defines the grove of that name (the ideas carrying the key), a defined grove is a named query over tags and other groves, and the two share one namespace in which a name has exactly one definition. That much is settled (see the section below). What still needs pinning down with the operator before the implementation birds can be written precisely: how groves appear on serialized rows, how they are shown next to tags, which names are reserved, and what a complement ranges over. This is a design session with the operator, not code.

## Solution

A short written decision, recorded in this bird when it lands (or as edits to the dependent implementation birds), that settles each open decision below, with an example `groves.typ` showing tag groves carrying policies, defined groves, a collision case and the display option.

## Method

**Settled by the namespace insight (2026-12-28), recorded here so the session doesn't reopen them:**

- *Defined grove vs authored tag with the same name.* One namespace means one definition per name. If `accessible` is defined as `public&open`, writing `tags: ("accessible",)` is a build error, because the name is derived and cannot also be authored. This is the "panic" option of the earlier list; "union" is ruled out because a hand-written tag would then override a boundary.
- *Valued tags as groves.* A valued tag `deadline=2026-03-01` puts its idea in the grove `deadline` (the key). A grove is never named for a key/value pair; a set picked out by value is a defined grove whose query compares values (syntax in the typed-tags bird).
- *Roles.* There are none. A build names one grove (`--input rookery-grove=<name>`); a role-shaped need is met by defining a grove.

**Open decisions (work through these with the operator):**

1. **Groves on rows.** Groves are derived tags, so the natural place for them on `ideas()` rows, the JSON serialization (`packages/core/schema.json`), the search index and feeds is beside the tags, marked as derived so a round trip doesn't turn them into authored tags (which the namespace rule would then reject). Or do they stay internal unless displayed? Tag groves need no extra field, since they are the tags themselves; only defined groves are in question.
2. **Display UX.** Rookery offers an option to show defined groves next to tags, slightly differentiated. Decide where the switch lives (a `rookery.with(display: ..)` key, a per-grove flag in `groves.typ` such as `show: true`, or both), what the difference is (CSS class only, so themes decide), and whether grove pills link anywhere (tag pills link to tag-prefix index pages today).
3. **Reserved names.** Besides `rookery` and `page`, are any other names reserved? A tag key may not be `rookery` or `page` either, since they share the namespace.
4. **What `!G` ranges over.** The settled text makes `!G` a subset of `rookery` (ideas only). Under the boundary model, the edges crossing `G` inward come from both `!G` and `page`. Confirm `!G` excludes `page`, so a query like `!private` never matches a page node.
5. **Typos in a build grove.** Every tag key is a grove, so a build given an unknown name (`--input rookery-grove=pubilc`) can't be told apart from a tag no idea carries, and builds empty. That fails closed. Decide whether that is enough, or whether core should panic when the build grove matches no idea.

**Context.** The cards currently render tag pills from core's card code in `packages/core/src` (the implementation bird for display names the exact site). Silos never appeared on rows or in display; groves are meant to.

**Not in scope:** boundary policies and handlers (the boundary-policy design bird), typed-value syntax (the typed-tags bird).

**Done when:** each decision above is recorded, and the implementation birds labelled `feat-groves` that depend on them are edited to match (`bd idea edit <id>`).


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