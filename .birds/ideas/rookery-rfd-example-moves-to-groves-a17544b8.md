---
id: rookery-rfd-example-moves-to-groves-a17544b8
short-id: a17
title: RFD example moves to groves
created-at: 2026-12-27T17:39:42+01:00
priority: 2
labels:
- feat-groves
deps:
- blocked-by:rookery-grove-namespace-and-derived-tags-00f6a75d
- blocked-by:rookery-grove-handlers-and-levels-35b2630b
- blocked-by:rookery-typed-tags-and-the-lean-model-1db62ae1
- blocked-by:rookery-does-core-need-kind-e03012b4
- blocked-by:rookery-grove-leftovers-federation-audit-f631b453
- blocked-by:rookery-rheo-injects-groves-typ-metadata-d8296922
- blocked-by:rookery-relations-on-the-page-grove-df91c159
closed: false
---
**Before flying:** this bird was filed before the groves design birds (labelled `feat-groves` and `human`) were settled. Those birds may change details here. If any of them recorded a decision that contradicts this text, the recorded decision wins. Report the contradiction rather than guessing.

Move the `examples/rfd` project and the docs from silos to groves. The example is the one real consumer of silos: ten RFDs are private, and a public build must contain none of them. After this bird it declares a `groves.typ` with a `private` grove and a `public` role, the public build passes the role, and `check-silos.sh` becomes a groves check proving the same absence guarantees.

Touches: examples/rfd/groves.typ, examples/rfd/content/_lib/rfd.typ, examples/rfd/content/_lib/rookery.typ, examples/rfd/rheo.toml, examples/rfd/Justfile, examples/rfd/check-silos.sh, examples/rfd/check-groves.sh, examples/rfd/readme.md, packages/core/readme.md, site/content/reference.typ, docs/partitions.md

## Sites (as of filing)

- `rg -n 'silos: \(public:' examples/rfd`: `content/_lib/rfd.typ:26`, the silo binding on `#rfd`. `PRIVATE` (the ten numbers) is defined at the top of the same file, and `check-silos.sh` keeps a copy.
- `rg -n 'rookery-silo=public' examples/rfd/Justfile`: line 21 (`build-public`) and line 32 (`check-error`, with `--input rookery-boundary=error`).
- `examples/rfd/rheo.toml` resolves rookery by `path = "../../.namespace/rookery"`, so the flight's own core is what the example builds against.
- Docs: `## Silos` (line 53) and `### Boundary` (line 86) in `packages/core/readme.md`; the `` [`silos`], `` row at `site/content/reference.typ:471`; the status note at the top of `docs/partitions.md`.

## Steps

1. Write `examples/rfd/groves.typ` declaring the grove `private` (tag `private`), a `public` role `!private`, and a relation `private <-> !private` at the level and handler the operator wants (suggested: `link`-level denied, i.e. `none` with the `strip` handler, matching today's public-build behaviour of keeping text and dropping links). Tag private RFDs `private` in `#rfd` instead of tagging public ones `public`, and remove `silos:`.
2. Register `groves.typ` in `rheo.toml` per the rheo bird. If that rheo feature hasn't landed, the Justfile passes `--input rookery-groves="$(typst query groves.typ '<rookery-groves>' --field value --one)"` instead; say which in the readme.
3. `build-public` passes `--input rookery-role=public`. Rename `check-silos.sh` to `check-groves.sh` and keep every assertion it makes today (no page, no link, no id, no body sample, Pagefind shards clean, the controls).
4. Replace `check-error` with a check that a build using the `error` handler fails on the public RFDs that cite private ones.
5. Rewrite the `## Silos`/`### Boundary` readme sections as `## Groves`, update the reference row, and change `docs/partitions.md`'s status note to point at groves.

## Not to do

- Don't change which RFDs are private.

## VERIFY

- `just example rfd compile` succeeds.
- `cd examples/rfd && just build-public` succeeds and runs `check-groves.sh` green.
- `rg -n 'silo' examples/rfd packages/core/readme.md site/content/reference.typ` prints nothing.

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