---
id: rookery-grove-handlers-and-levels-35b2630b
short-id: '35'
title: Grove handlers and levels
created-at: 2026-12-27T17:39:35+01:00
priority: 4
labels:
- feat-groves
- human
deps: []
closed: false
---
A relation between two groves sets one of four levels, `none`, `link`, `preview` or `full`, and only `none` calls the relation's handler. The levels and handlers are settled in outline but not in detail: what exactly a `preview` renders, what a handler is passed and returns, which handlers are built in, and how each reference function degrades. Those details shape the public API of `groves.typ` and of four core functions, so they need deciding with the operator before the relation implementation birds are written. This is a design session, not code.

## Solution

A recorded decision covering each open question below, with the handler signature written out as Typst and a table: reference function × level → what renders.

## Method

**Open decisions:**

1. **Handler signature.** The operator wants handlers to see the target's grove names and tags, so a relation can choose to reveal them in a redaction. Decide the argument record. A proposal is `(kind:, target-id:, text:, groves:, tags:)`, where `kind` is `hyperlink`/`ref`/`idea-href`/`window`/`idea-body`/`backlink`/`outline`. Should the target's title or body ever be passed? Passing them lets a handler leak exactly what the grove protects; the suggestion is never. Decide the return value: content, or `none` to strip.
2. **Built-in handlers.** At least `error` (fail the build naming both ideas, both groves and the relation), `strip` (keep the link text, drop the link; render nothing for a window/transclusion) and a stub with a small template (e.g. `[{groves}]` → `[private]`). Lean will only generate built-ins at first, so decide their names and parameters as data in the `<rookery-groves>` metadata, and how a custom Typst handler is referenced by name.
3. **Handler scope.** Is the handler set per relation (settled direction: relations carry handlers), and is there a per-build default when a relation names none?
4. **What `preview` shows.** Title and tags without the body is the starting point. Decide whether it includes the date, the derived label when there's no title, and whether it links through.
5. **Degrade table.** Fill in, for `#hyperlink`, `@idea:x`, `#idea-href`, `#window`, `#window(tagged:)`, `#idea-body`, backlinks, `#ideas-outline`, panels and `ideas(as:)`, what each renders at each level. Settled points: a reference needing more than the relation allows degrades to the highest level allowed; tag-selector matches degrade per level and are dropped under `none` rather than sent to the handler; `#idea-href` presumably returns `none` (or the handler's verdict) below `link`.
6. **References to role-absent ideas.** An idea present in the build may reference one the role made absent. The operator's answer was that the relation between the two ideas' groves decides, with the handler able to show the absent idea's groves or tags. Core would record the absent idea's groves (its tags are known when `#idea` runs the gate) alongside its id in `_excluded-ids`. Confirm, and decide whether this replaces `--input rookery-boundary=strip|error` entirely.

**Context.** Today `_cross-boundary` in `packages/core/src/base.typ` is the single choke point where `#hyperlink`, `#window`, `#idea-body` and `#idea-href` meet an excluded idea, and `strip` behaviour is documented under `### Boundary` in `packages/core/readme.md`. Handlers generalize that choke point.

**Not in scope:** namespace questions (D1), typed values (D3).

**Done when:** the signature, built-ins and degrade table are recorded, and the `feat-groves` implementation birds that depend on them are edited to match.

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