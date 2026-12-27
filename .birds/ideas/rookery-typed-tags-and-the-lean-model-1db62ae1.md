---
id: rookery-typed-tags-and-the-lean-model-1db62ae1
short-id: 1db
title: Typed tags and the Lean model
created-at: 2026-12-27T17:39:35+01:00
priority: 4
labels:
- feat-groves
- human
deps: []
closed: false
---
Rookery's tags are untyped strings (optionally carrying a value), checked against per-package `schema.json` files. Groves add security boundaries defined as queries over those tags, and the operator wants to be able to *prove* things about them: that two groves are disjoint, that no two relations can conflict, that a role excludes a grove, and how packages' tags interact. The chosen route is Lean as an optional, parallel modelling language, typed from the start. The shape of that Lean model, and how its output reaches Typst, needs designing with the operator. This is a design session, not code.

## Solution

A recorded design for: the Lean types for core's ideas and tags and for a package's tags; the query syntax for typed values; the set of properties Lean proves; what Lean generates (`groves.typ`, schema exports); how Lean runs in rookery's CI; and how parity fixtures pin core's Typst evaluator to the Lean semantics.

## Method

**Open decisions:**

1. **Tag types.** Which value types (enum, date, number, string, list?) and how a package declares its keys. Does the Lean export replace `packages/<pkg>/schema.json` (JSON Schema 2020-12 today, checked by `just validate-schemas`), or generate it?
2. **Typed-value query syntax.** Today a search query is bare words plus `tags:x` (prefix-matched, folded). Grove queries match only tags, so the `tags:` prefix adds nothing there. Candidates: `deadline=2026-*` (adds `=` to the frozen escape set `( ) | & ! \`, a breaking change for search, where `=` is literal today), `deadline:2026-*` (collides with search's `field:value`), or typed comparisons (`deadline < 2027-01-01`, `state ∈ {published, committed}`). Decide the grammar for typed comparisons, and how strict mode treats them.
3. **What Lean proves.** Keys-only boolean queries are decidable with `decide` for realistic atom counts; typed comparisons need decision procedures over each value type. Decide the target theorems: disjointness, conflict-freedom of relations (the *static* conflict check; core also checks conflicts per reference at build time), role exclusion, acyclicity of grove definitions.
4. **Generation.** Lean emits `groves.typ` (basic built-in handlers only at first; see D2) and per-package schema exports. Decide where generated files live and whether they're committed.
5. **CI.** The operator wants Lean to be a significant part of rookery's own CI, but never required to build a rookery. Decide what CI runs (proofs, regenerating and diffing generated files, parity fixtures). Note the machine setup: `elan` is global; a project pins its Lean version with a `lean-toolchain` file plus the `lean4-nix` flake input (`/etc/nixos/docs/lean.md`). The repo root `flake.nix` devShell would need Lean for CI.
6. **Parity.** Lean proves properties of the declaration, not of core's Typst evaluator. Decide the fixture format: Lean generates (query, tags) → bool cases and Typst must agree on every one, like `just parity` in `packages/search` pins `tagquery.typ` to `tagquery.js` today.

**Context.** There is no Lean in the repo yet. Kinds (`packages/core/src/kind.typ`) currently point at a `schema.json` `$defs` entry and each declares its tag in `x-rookery.kinds`; D4 asks whether `kind` survives, which interacts with how package tag types are declared here.

**Not in scope:** namespace semantics (D1), handler API (D2).

**Done when:** the design is recorded, and the `feat-groves` implementation birds for the query grammar and the Lean project are edited to match.

## Groves: design settled so far

Groves replace silos in `@rookery/core`. A silo split ideas into mutually exclusive named
groups (first match by tag or kind, else a fallback), and a build admitted some of them with
`--input rookery-silo=<names>`. Every admitted silo could reference every other one freely,
and one global `--input rookery-boundary=strip|error` decided what a reference to an excluded
idea did. Groves are a more powerful abstraction. They define how sets of ideas may interact,
and which ideas exist for a given user role, rather than just which mutually exclusive sets
exist. These decisions were settled with the operator in an interactive design session
(2026-12-27):

**Sets**
- A **grove** is a set of ideas defined by a query over tags, e.g. `!(public|open)`. A grove
  is a *derived tag*: groves and tags share one namespace, every tag is also a grove of the
  same name, and queries mix tags and groves freely. Grove definitions must be acyclic.
- **`rookery`** is the reserved grove of all ideas. Defining a grove `G` also gives the
  complement `!G`, and both are subsets of `rookery`. Treating a whole rookery as a grove
  matters because groves are meant to become the unit of *federation* between rookeries.
- **`page`** is a reserved grove holding every reference site that is not an idea: vertebra
  prose, the global search modal, the `/ideas/` index pages and feeds. It is **not** a subset
  of `rookery`, so `rookery` stays "all ideas". Relations may name `page`.
- Groves can be shown alongside an idea's tags (a UX option), with a small visual
  difference between authored tags and groves. In the example, an idea tagged `public` and
  `open` shows the grove `accessible` (`public&open`) next to them.
- Kinds are, in the operator's view, just tags. Whether core needs `kind` at all is a
  separate design bird.

**Roles and builds**
- A **role** is a query over groves (and tags), using the same grammar, e.g. `public|open`.
  Roles can be named (`reader: "public|open"`) and a build can also be given a raw
  expression. The default build is the `rookery` grove (everything).
- **Ideas the build's role cannot see must not exist in the build**: no card, label,
  registry entry, minted page, `ideas()` row, search row, feed item or backlink. That is
  exactly the absence silos achieve today, and it relies on the same constraint: `#idea`
  decides without `#context`, from `sys.inputs` plus plain arguments, because four sites walk
  the idea marker as raw content before the page renders (`_flatten` in `transclusion.typ`,
  `_outbound` in `links.typ`, `_footnotes` in `pure.typ`, `_ideas-outline-data` in
  `outline.typ`).
- `ideas()` with no arguments returns every idea the role admits (it cannot get around the
  role, because absent ideas don't exist). `ideas(as: "<grove>")` narrows further to what
  that grove may see under the relations.

**Relations**
- A **relation** joins two groves (or tags) and sets one **level**. To begin with, relations
  are **bidirectional**; a different role is expressed by defining a new grove.
- The levels, lowest to highest:
  - `none`: forbidden. Every reference goes to the relation's **handler**.
  - `link`: `#hyperlink`, `@idea:x` and `#idea-href` with the title, plus backlinks.
  - `preview`: adds a `#window` showing the title and tags but not the body.
  - `full`: adds the full `#window`, `#idea-body` transclusion and outline entries.
  A reference that needs more than the relation allows **degrades** to the highest level
  allowed (a window becomes a preview or a link). Only `none` calls the handler.
- A **handler** decides what a `none` reference produces: a build error, stripping the link
  (keeping its text), or a transform (e.g. render `PRIVATE`). There is no separate
  "existence" level: a stub showing that an idea is there is a handler choice. Handlers get
  access to the target's grove names and tags, so a relation can choose to reveal them in a
  redaction. Only basic built-in handlers are needed at first.
- Tag-selector listings (`#window(tagged: ..)`, panels) **degrade per level** for each match
  too, and drop the match under `none`, rather than sending it to the handler.
- **Default: ideas connect freely.** An undeclared pair of groves has *no opinion*. A
  reference is governed by the declared relations that apply to it, and is `full` when none
  apply. A grove relates to itself at `full`. `rookery` cannot appear in a relation (it
  overlaps everything; use `!G`).
- A **conflict** is two declared relations disagreeing on the same reference (e.g. an idea in
  both `team` and `private`). Conflicts are a **build error** for now. They are detected both
  statically (by Lean, see below) and by core on each actual reference, so a project that
  never runs Lean still fails at the first conflicting reference.
- Markup `@idea:x` references are intercepted by core with a `show ref` rule and follow the
  same levels and handlers. A reference to an idea the *role* made absent still fails with
  Typst's own missing-label error, which no package can intercept.

**Declaration and its route into core**
- Groves, roles, relations and handlers are declared in one project file, **`groves.typ`**.
  It exposes the data parts (grove queries, roles, relation levels, handler names) as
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

**Query language**
- The tag-query grammar moves from `@rookery/search` (`src/tagquery.typ` and its JS twin
  `src/tagquery.js`, pinned by `just parity`) into core. `search` stays as a set of
  interfaces over it.
- Grove and role queries parse in a **strict mode**: a malformed query is a build error
  (search's lenient mode silently repairs `!(public|open`), and matching is exact unless `*`
  is written (search prefix-matches). Search keeps the lenient mode.
- Queries must match **valued tags**. Their syntax follows from typed tags (Lean bird).

**Lean**
- Lean is an optional, parallel language. It is **never required to build** a rookery (PDF,
  HTML or EPUB), but it is a significant part of rookery's own CI.
- Core and each package define their idea/tag types in Lean, **typed from the start**
  (keys with typed values: enums, dates, numbers, strings), so the interactions between
  packages, groves and roles can be reasoned about and proved (e.g. disjointness, no
  conflicting relations).
- Lean **generates `groves.typ`** (basic handlers only at first) and each package's tag
  schema export. Core checks every idea's tags against the exported schemas at build time,
  with no Lean involved.
- Lean proves properties of the declaration, not of core's Typst evaluator, so generated
  parity fixtures pin the Typst query evaluator to the Lean semantics, the way `just parity`
  pins `tagquery.typ` to `tagquery.js`. No Typst-to-Lean toolchain is needed.

**Migration**
- Silos (`idea.with(silos: ..)`, `--input rookery-silo=`) are removed outright in a breaking
  minor bump of core. The only consumer, `examples/rfd` (and its `check-silos.sh`), moves to
  a `groves.typ` with a `public` role. `docs/partitions.md` is the older design that silos
  superseded.