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
- blocked-by:rookery-grove-s-missing-values-and-negation-in-30b0ebfc
- blocked-by:rookery-grove-parameters-environment-and-9849f389
- blocked-by:rookery-the-idea-type-grove-defines-1b5c2168
closed: false
---
**Grove** (in full, the grove query language) is the query language over tags: a query picks out a set of nodes, and a set of nodes is a grove, so the language's existence is what produces groves. Its atoms are grove names (every tag key is one), a defined grove is a named query, and every boundary policy carries a query over the far end of an edge, so queries carry security weight. Its shape is settled in outline with the operator (2026-12-28, see the section below): a **subset of Typst's expression syntax**, with three semantic rules of its own, and a **JSON syntax tree** with a JSON Schema as its wire, disk and declaration form. This bird turns that outline into a specification. How grove is *implemented* is a separate design bird. This is a design session with the operator, not code, and it follows the boundary-policy design bird.

## Solution

A recorded specification of grove: the Typst subset it accepts (grammar), the JSON syntax tree and its JSON Schema (draft, as it will land in `packages/core/`), the text ↔ JSON mapping, the denotation (each query to a set of nodes, given grove membership), the type rules against tag types, and the list of what is deliberately not in the first version. Written so that any implementation (Lean, Rust, or Typst/JS twins; see the implementation bird) can be checked against it, and so that Lean can transcribe the denotation directly.

## Method

**Settled (2026-12-28), recorded here so the session builds on it:**

- *Text syntax.* Valid Typst code: `and`, `or`, `not` (Typst precedence: `not` below comparisons, `and` above `or`), `==`, `!=`, `<`, `<=`, `>`, `>=`, `in`, `not in`, parentheses, dotted paths (`a.date`), pure method calls (`starts-with`, `contains`, `year()`, ...). Kebab-case tags are already Typst identifiers (`in-progress`).
- *Literals* are Typst constructors and literals: `"text"`, ints, floats, `true`, `false`, `none`, `datetime(..)`, `duration(..)`, labels (`<idea:osei>`), arrays for `in`. They are exactly Typst's `repr` output, so `repr` is the canonical serializer. Verified in Typst 0.15.1: `eval("datetime(year: 2025, month: 11, day: 8)", mode: "code", scope: (:))` and `eval("<idea:osei>", mode: "code")` return real values.
- *Types follow Typst.* Comparing a date-only datetime with a full datetime is an error in Typst (`cannot compare date and datetime`), and so in grove; conversion goes through methods (`a.when.year()`, or constructing a date from `year()`/`month()`/`day()`). Typst datetimes have no zone; a literal with a zone is rejected.
- *Three semantic rules* that depart from Typst evaluation: a bare name tests that the tag (grove) exists; `==`, `in` and the orderings are false on a missing value, not an error, while `!=` and `not in` are shorthand for `not (==)` and `not (in)` and so true on one; `not` is set complement. Grove therefore needs its own evaluator and cannot be plain `eval` with a scope (a name cannot be both a boolean and the dictionary `a.date` reaches into).
- *Authoring in Typst.* A query is written as a raw block so it needs no escaping: `` grove(`team and not contractor`) ``, or a ```` ```typc ```` block for editor highlighting (`.text` and `.lang` verified). Computed values are parameters: `` grove(`a.date > cutoff`, cutoff: datetime.today() - duration(days: 30)) `` substitutes `repr(value)` for `cutoff`; a parameter named like a grove panics. **Reopened:** text substitution is an injection risk and ties canonical text to an unspecified `repr`; the grove parameters bird (`984`) decides AST-level binding instead.
- *Scope of the guarantee.* Rookery guarantees boundaries between ideas in its build artifacts (a build of a grove) and nothing about how a rookery is edited. Edit-time access control lives in birds, where a role names exactly one grove and the `bd` CLI is the boundary. Grove serves both, so its semantics have to hold up when a query decides access, not just what a page renders.
- *Missing values (settled with the missing-values bird, `30`).* On an idea without `todo`, or with `todo` but no `state`, `todo.state != "done"` is true and `todo.state == "done"` is false. Excluding those ideas is written out: `todo and todo.state != "done"` requires the tag, and `"state" in todo and todo.state != "done"` requires the key (`in` on a dictionary tests its keys, and is false when the dictionary is missing). A bare path (`todo.state`) is not an existence test, since in Typst it evaluates to a value. De Morgan holds for `!=`/`not ==` and `not in`/`not (in)`, and not for the orderings: `deadline < d` and `not (deadline >= d)` differ on every idea without `deadline`. A grant should prefer a positive comparison listing allowed values (`todo.state in ("open", "blocked")`), which fails closed.
- *JSON form.* The syntax tree, round-tripping exactly with the text: `{"and": [...]}`, `{"or": [...]}`, `{"not": q}`, `{"tag": "a"}`, `{"cmp": ">", "path": ["a", "date"], "value": {"datetime": {"year": 2025, "month": 11, "day": 8}}}`; literals carry their Typst constructor's named fields (`{"duration": {"days": 3}}`, `{"label": "idea:osei"}`). MongoDB query documents are the closest relative (their `$not` also matches documents missing the field), but they do not round-trip with the text, so grove uses its own tree.
- *Search.* `@rookery/search` keeps its terse, lenient bar (`(!a)&b`, `field:` atoms, scoring words, prefix matching), compiled into grove's JSON form.

**Open decisions:**

1. **The subset, exactly.** Which constructors (`datetime`, `duration`, later `version`?), which methods (proposal: `starts-with`, `ends-with`, `contains`, `year`, `month`, `day`, `len`), array literals only on the right of `in`, and whether closures (`a.authors.any(x => x == "lox")`) are in a later version for list-valued tags. Decide too whether "containment and emptiness stay decidable" is a rule for admitting a feature: the most useful static check for roles is "can this grove ever contain an idea tagged `private`?", over every possible tag assignment. Boolean structure plus orderings on dates and ints keeps that tractable; string methods (`starts-with`, `contains`) make it a string-constraint problem, and closures make it much harder.
2. **The JSON tree, exactly.** Node names, how methods appear (`{"call": "starts-with", "on": path, "args": [...]}`?), how paths address nested dictionaries and arrays, whether the declaration may also carry query *text* (parsed by core) or only trees, the `param` and environment nodes the grove parameters bird reserves, how numbers carry Typst's int/float distinction (JSON has one number type, and Typst's `1 == 1.0` is true), and the schema's `$id` (`https://tangled.org/fcl.ohrg.org/rookery/core/<version>/grove.schema.json`, beside `schema.json`).
3. **Denotation.** `⟦g⟧` = members of `g`; `⟦not q⟧ = U \ ⟦q⟧`; `⟦a and b⟧ = ⟦a⟧ ∩ ⟦b⟧`; `⟦a or b⟧ = ⟦a⟧ ∪ ⟦b⟧`; `==`, `in` and the orderings denote the ideas whose path resolves to a value of the literal's type satisfying them; `⟦p != v⟧ = U \ ⟦p == v⟧` and `⟦x not in L⟧ = U \ ⟦x in L⟧`. Decide the universe `U`: all ideas (`rookery`, so `not private` never matches a `page` node) or all nodes, which matters because policy queries are evaluated over an edge's far end. Decide whether `true`/`false` alone are queries (the universal and empty grove).
4. **Defined groves inside the language.** A defined grove's name denotes its query's set; definitions form a DAG. Whether a path into a defined grove (`accessible.date`) is an error, and whether `page`/`rookery` may appear in queries.
5. **Type checking.** A query is checked against the tag types the typed-tags bird defines before evaluation (an unknown path or a mismatched literal is an error), since Typst raises a hard error on a kind mismatch and the browser side sees only serialized rows. Decide what happens for a tag with no declared type: compare dynamically and treat a mismatch as false, or reject. "False" combines with `not` into "true", so this answer follows the missing-values bird (`30`), which has settled missing values (`!=` and `not in` are shorthand for `not (..)`) and still decides mismatched ones.
6. **Names that are not Typst identifiers, and wildcards.** Tags containing spaces or `.` need an escape (`tag("weird name")`?), unless rookery requires tag keys to be identifiers. Typst keywords aren't usable as bare names either (`none`, `auto`, `true`, `false`, `in`, `not`, `and`, `or`, `context`, `import`, `let`, …), nor are keys starting with a digit (`2025-plan`), so the escape or the restriction has to cover those too. `in` on a dictionary tests keys and stays, since `"state" in todo` is grove's key-existence test; `contains` means different things on strings, arrays and dictionaries, so decide whether grove keeps its overloads. Key wildcards (`proj-*`) are not Typst: a function (`prefix("proj-")`), or none in grove at all. If wildcards exist, also decide what they mean inside a boundary policy's query (e.g. a policy granting every `proj-*` grove): whether a wildcard matches tag keys only or defined groves too, and whether a policy may contain one at all, since it grants to groves that don't exist yet.
7. **Paths start at the idea.** Grove's idea type (`rookery-the-idea-type-grove-defines-1b5c2168`) puts `id`, `title`, `created`, `body` and `tags` at a query's first layer, with tags beneath. That bird decides whether a bare name still means a tag (`todo.state` as shorthand for `tags.todo.state`, with the five field names reserved) or every path is spelled from the idea; the grammar, JSON `path` and denotation here follow it.
8. **Errors.** The full list of what grove rejects, with messages that name the query.

**Co-design.** The typed-tags bird decides tag types (which follow Typst's); this bird decides how grove compares them. The kinds bird folds into the typed-tags bird if Lean declares package tag types. The three are best settled in one session, after the boundary-policy design bird.

**Not in scope:** how grove is implemented (the implementation design bird), policy shape (the boundary-policy design bird).

**Done when:** the specification and a draft JSON Schema are recorded here, and the birds that implement grove are edited to match.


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
    e.g. `accessible: "public and open"`. Definitions must be acyclic.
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
  `--input rookery-grove=<name>`, and the default is `rookery` (everything). When no existing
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
  outgoing one), a **level** and a **handler**, e.g.
  `private: (in: ((query: "team", level: "link"), (query: "page", level: "none", handler: "strip")))`.
  This replaces pairwise, bidirectional relations between groves: a policy is owned by the
  grove whose boundary it guards, and its query names the groves on the other side.
- **Within one grove**, an edge crossing its boundary is governed by the **least restrictive**
  of that direction's policies whose query matches the far end, so policies grant. **Across
  groves**, the boundaries an edge crosses compose by **most restrictive wins** (below), so one
  grove's grant can never override another grove's protection. Near-end refinement (e.g.
  drafts inside `private`) is a narrower defined grove (`private-draft: "private and draft"`)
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
- The query language over tags is **grove** (in full, the grove query language): a query
  picks out a set of nodes, which is a grove, so the language's existence is what produces
  groves. Its atoms are grove names (every tag key is one), and a defined grove is a named
  query. It is specified in its own design bird. Why grove takes this shape rather than SQL,
  CEL, Datalog or the DEVONthink-style syntax search had is recorded in `docs/grove.md`.
- **Grove defines the idea type** that rookery and birds implement: a query reaches `id`,
  `title`, `created`, `body` and `tags` as its first layer, with typed tag values beneath
  `tags`, and nothing in the type assumes the body is Typst. Birds' `labels` become `tags`.
  The type is designed in its own bird (`rookery-the-idea-type-grove-defines-1b5c2168`).
- **Text syntax is a subset of Typst's expression syntax.** Every grove query is valid Typst
  code: `a`, `a and b`, `(a or b) and not c`, `not a or (b and c)`,
  `a.date > datetime(year: 2025, month: 11, day: 8)`, `todo.state in ("open", "blocked")`,
  `meeting.with == <idea:osei>`, `project.name.starts-with("rookery")`. Literals are
  Typst's own constructors, which are exactly what Typst's `repr` prints, so Typst generates
  grove's canonical literal text. Values follow Typst's type system (comparing a date with a
  datetime is an error, as in Typst). In Typst source a query is written as a raw block,
  e.g. `` grove(`team and not contractor`) ``, so it needs no escaping, and computed values
  are passed as parameters that `grove(..)` substitutes with `repr`.
- **Grove semantics depart from Typst evaluation in three rules:** a bare name tests that the
  tag (grove) exists; `==`, `in` and the orderings are false on a missing value rather than an
  error, while `!=` and `not in` are shorthand for `not (==)` and `not (in)`, so true on one
  (`todo.state != "done"` matches an idea without `todo`; `todo and todo.state != "done"`
  does not); and `not` is set complement, so `not G` is exactly the complement of `G`. This
  is two-valued logic, deliberately unlike SQL's `NULL`.
- **Grove has a JSON form**, its syntax tree, which round-trips exactly with the text and is
  validated by a JSON Schema in core: `(a or b) and not c` is
  `{"and": [{"or": [{"tag": "a"}, {"tag": "b"}]}, {"not": {"tag": "c"}}]}`, and a literal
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