# CLAUDE.md — rookery

The `@rookery` family of [Rheo](https://rheo.ohrg.org) Typst packages: atomic,
interlinked, transcludable notes (`core`), fuzzy search over them (`search`),
a dated lifecycle log (`timeline`), todos/epics/a dependency DAG (`todos`),
a BibTeX reader and `#citation` note
constructor (`bibtex`), an endlessly scrolling presentation over notes
(`slipshow`), a board of draggable cards for arranging notes by hand
(`pinboard`), venues with their calls and deadlines (`cfps`), university
course sections, imported from registrars (`courses`), and dated, placed
events and meetings (`events`, whose `#meeting` replaces the released
`@rookery/meetings` 0.2.x). Each package is one directory,
`packages/<name>/` (e.g. `packages/search/`), holding only its current source;
the version is whatever its `typst.toml` declares, and older versions exist only
as tarballs at releases.ohrg.org. `packages/` is the namespace root, and
`packages/readme.md` draws the dependency tree. A project resolving `@rookery`
from a git ref sets `subdir = "packages"` in its `[packages.rookery]` table;
that needs rheo 0.7.2 or later, which resolves a flat `<name>/` directory
holding the requested version (the Typst-layout lookup still comes first). A
project reading a checkout sets
`path = "<checkout>/.namespace/rookery"`, the view `scripts/namespace-view.sh`
builds (a `<name>/<version>` symlink per package to `packages/<name>`, from each
manifest; rerun it after a version change). `examples/` holds four rheo projects, each a
combination of packages worth reaching for (`rfd`, `research`, `project`,
`teaching`); `just example <name> {serve|compile}` builds or serves one. Each package
mirrors the same layout: `typst.toml`, `src/`, and a `Justfile`, plus a
`flake.nix` where the package pins a toolchain of its own (`search` for
node/pnpm, `slipshow` likewise). Four of them (`search`, `todos`, `slipshow`,
`pinboard`) also ship JS via `package.json`/vite — see "Pure-Typst packages"
below for the six that don't.

This repo was split out of `rheo-packages` (`freecomputinglab/rheo-packages`)
on 2026-08-30, once `@rookery` needed a repository URL of its own to resolve
as a git-backed namespace — see that repo's `CLAUDE.md` and its
`rheo-packages-prerelease-coords` decision record for why coordinates never
change and a namespace is instead backed by a git ref declared in a
project's `rheo.toml`.

`search` (fuzzy search over a rookery — ranking, a JSON index, an embeddable
search bar, and an overlay search modal) imports `core` for its `ideas()` and
`idea-href()` primitives. It is built like every other JS package here; core
is not. A project using it must import BOTH in its own `.typ` files — see
that package's readme for why.

`todos` then imports `search` in ONE file, `table.typ`, which builds
`#todo-table` atop that package's `#panel`, with pills that know the todo
graph. That edge was forbidden until it was needed: `ready` and `blocked` are
derived in `todos` and nowhere else, so a panel that cannot press them is the
one thing every consuming site hand-rolls. `#todos-search` still reaches for
nothing in `search` — see that package's `search.typ` for which half of the
old rule still holds.

Those two edges are not the whole graph. Every package imports `core`, and
two also import `timeline`:

```
core      -> nothing
search    -> core
bibtex    -> core
slipshow  -> core
timeline  -> core
todos     -> core, timeline, search, slipshow
pinboard  -> core
cfps      -> core, timeline, todos
courses   -> core, events
events    -> core
```

`timeline` is `todos`'s heaviest edge — six files import it:
`src/skin.typ:19-20`, `src/views.typ:21`,
`src/graph.typ:8`, `src/table.typ:31`, `src/todo.typ:4`, `src/tags.typ:37`.
Its `slipshow` edge is one file, `src/deck.typ:27`, and its `search` edge is
the one file described above, `src/table.typ:29`.

`cfps` is the only package importing `todos`, and it does so because a cfp IS a
todo: `#cfp` mints through `todo(..)` rather than hand-rolling a closing flag,
so closedness, priority and the dated log all come from the packages that
already define them. Both of its source files carry all three edges —
`src/cfp.typ:31-34` and `src/panel.typ:16-18`.

## Versioning

Each package's version is the one its `typst.toml` declares. The in-tree
version is always unreleased: releasing a version bumps the package to its next
patch.

- **Semver while 0.x.** A minor bump is breaking (a changed signature or
  output); a patch is a fix or a new opt-in flag.
- **Ranges.** Typst imports are exact-only, so each package declares what it
  supports in its manifest, one entry per rookery package its `src/` imports
  (hard edges only; `core` has no table):

  ```toml
  [tool.rookery.requires]
  core = ">=0.2.0, <0.3.0"
  timeline = ">=0.2.0, <0.3.0"
  ```

  Typst ignores `[tool.*]`. The default range for a dependency is
  `>=<current>, <0.(minor+1).0`. The exact `@rookery/x:v` pin in `src/` is always
  the in-tree version.
- **`just bump PKG` moves in place.** It moves PKG to its next patch,
  rewriting its manifest and every `@rookery/PKG:` pin in `packages/`, `site/`,
  `examples/` and `docs/`. `just bump PKG --minor` is the breaking-change bump:
  it moves to the next minor and also moves its dependents' ranges. There is no
  cascade, because in-tree versions are always unreleased and a dependent's
  range already admits a patch. `--dry-run` prints the plan. The logic is
  `scripts/versions.py`.
- **`just check-versions` enforces it.** Each spec names the version its
  package's manifest declares; every pin in a package sits inside its declared
  range; every import has a range; a package's transitive closure holds one
  version of `core` and of each sibling. `site/` and every project under
  `examples/` are checked as consumers: each may pin packages that import only
  one version of `core` between them (two cores collide on `core.css`), and
  every pin must name the version a manifest declares.
- **`just check-unreleased` runs in CI.** It fails when a package's in-tree
  version is already published at releases.ohrg.org, which means a release was
  cut without the bump after it. Fix it with `just bump <name>`.
- **Releases are cut by pushing a tag**, as in rheo. The Tangled repo has only
  `main`; there is no `dev`. To release a package version:
  1. Land the version on `main` (`just check-versions` passes; the `check`
     workflow is green).
  2. Run `just release <name>-<version> [...]` (e.g. `core-0.2.2`). It tags
     `main@origin`, checks the manifest, existing tags, existing releases and
     unreleased rookery imports, asks before pushing, then bumps each pushed
     package to its next patch with `just bump`; the bump is a working-copy
     change, so describe and push it. `--dry-run` runs the checks and stops.
     One tag releases one package version. Several tags go in dependency
     order. `just tag-release` does the tagging half alone.
  3. The `publish-packages` workflow runs `.tangled/scripts/release-package.sh`.
     It fails if `packages/<name>/typst.toml` is missing or does not declare
     that version, skips a version already in the bucket, and otherwise builds
     the archive and uploads it to
     `tangled/fcl.ohrg.org/rookery/<tag>/<tag>.tar.gz`.
  4. Check `https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/<tag>/<tag>.tar.gz`
     returns 200. A project selects it with
     `[packages.rookery] releases = "fcl.ohrg.org/rookery"` in `rheo.toml`.

  A manual run of `publish-packages` builds every package
  and publishes nothing. A push to `main` publishes nothing.
- **`@rheo/rehydrate` is an external exact pin** (`0.1.0`), outside this policy.

## Build

- Per package: `cd packages/<name> && just build` (copies/bundles `src/` into
  `dist/`, where applicable). `dist/` is gitignored — it is a build artifact.
- All packages: `just build` at the repo root (walks every nested `Justfile`).
- There is no separate linter. "Lint" = the package builds and its demo/test
  project compiles with `rheo compile`.

## Comment style

A comment here describes the code as it stands. Not how it got that way, not
what it replaced, not which version moved it — a reader arriving cold needs the
current shape and the reasons it holds, and everything else is a diff they can
read in `jj log` if they want it.

- **Describe the present.** Say what the code is and why it is that way. Never
  what it used to be, what moved where, which release changed it, or that
  something "is gone". "The scorer lives in `score.typ`" is worth a line; "the
  scorer used to live in `tagquery.typ`" is worth none.
- **No issue ids.** Never name a bird, a bookmark or a branch. The
  argument for a line has to stand on its own, because most readers of it have
  no access to the tracker and no interest in one.
- **Keep the measurement, drop the lab notebook.** A number that justifies a
  constant stays, and says what it buys: 48 terms, a 40% document-frequency
  ceiling, 12 keyword chips. The machine it was measured on, the date, the
  baseline it beat and the alternatives that lost do not — unless a future
  reader would otherwise retune the number, and then one sentence, not a
  paragraph.
- **One header per file, no interior banners.** The first comment block says
  what the file is. A `// ---- Some Section ----` divider restating it is
  forbidden: the module is the section, and a file needing dividers is a file
  wanting to be two.
- **Comment the non-obvious.** A comment restating the line under it earns
  nothing. What earns its place: a constraint the code cannot express (a
  stylesheet rule the script depends on, an import order a closure makes
  load-bearing), a contract a caller would otherwise get wrong, a rule shared
  with another language.
- **Declarative and concise.** Present tense. Emphasis capitals are for the one
  claim in a block that carries it, not for every second clause, and a comment
  should not argue with mistakes its reader has not made yet. Aim for files
  where comments are a minority of the lines.

The one exception is **parity**. A comment may name its counterpart in the other
language — `score.typ` naming `src/score.js`, `tagquery.typ` naming
`src/tagquery.js`, either naming `just parity` as what pins them — because that
is a present-tense fact about how the code is arranged, and the two halves
cannot be changed apart.

## Local development against a live rheo project

Every in-repo rheo project reads `@rookery` through `path = "…/.namespace/rookery"`,
the symlink view `scripts/namespace-view.sh` rebuilds from the package manifests
(it is gitignored). The recipes that run rheo run the script first; rerun it by
hand after adding or bumping a version.
`just link-cache` links that view as the `rookery` namespace, as CI does, and is the usual way to set this up.
It refuses to run from a birds flight, whose directory does not outlive it, and
refuses to replace a real directory that holds packages or live links. Rerun it
after a bump, or run any recipe that runs `scripts/namespace-view.sh`.

`@rookery/<pkg>` resolves from the Typst package cache
(`~/.cache/typst/packages/rookery`). As in `rheo-packages`, that entry can be
the symlink `link-cache` makes or a real directory holding downloaded copies of
published releases — check which one is there before trusting an edit to show
up:

```sh
ls -la ~/.cache/typst/packages/ | grep rookery   # a symlink to .namespace/rookery, or a real directory?
```

To link a single package from a different checkout, make that checkout's own
`.namespace/rookery` the target, or place a `<pkg>/<version>` symlink to its
`packages/<pkg>` inside a real `rookery` directory. The link path must not
exist yet: `ln -sfn TARGET DIR` where `DIR` already exists as a directory
writes the link *inside* it, leaving a self-referential nested symlink — `rm
-rf` the stale entry first, then confirm with `jj status` that nothing landed
in the tree.

Then `just build` the package (skip this for `core`/`timeline`/
`bibtex`/`cfps`/`courses`/`events`, the six dist-less pure-Typst packages — see "Pure-Typst
packages" below) and `rheo
compile` a test project that imports it. No per-package devShell needed
either for most work: this repo's own root `flake.nix`/`.envrc` provide
`just` and `typst`, and direnv finds them by walking up from anywhere under
the repo. `search` and `slipshow` each carry their own `flake.nix`
on top of that, for `node`/`pnpm` pinned to that package specifically.

## Pattern: consuming the injected `rheo-context`

Core rheo injects per-file build context that a package cannot read
implicitly — a Typst function captures its definition scope, not the call
site. There are two valid patterns, depending on what the package needs.

### Pattern A — template packages: explicit `ctx:`

A package that needs the CURRENT FILE's own handle (for a per-page template,
nav, etc.) takes it as an explicit parameter, because only the call site (the
vertebra itself) has `rheo-context` in scope:

```typ
#import "@rookery/<pkg>:x.y.z": template
#show: template.with(ctx: rheo-context())
```

**Guard requirement (do this in every package using this pattern):** assert
that `ctx` is a valid rheo-context and fail with a message pointing to rheo.
Put the assert at the top of the template, before any use of `ctx`:

```typ
#let template(ctx: none, doc) = {
  assert(
    type(ctx) == dictionary and "handle" in ctx,
    message: "@rookery/<pkg>: the template needs the per-file `rheo-context` "
      + "injected by Rheo. Apply it as `#show: template.with(ctx: rheo-context())` "
      + "and compile the project with Rheo (https://rheo.ohrg.org), not native Typst.",
  )
  // ...
}
```

This catches the common misuses: `ctx` omitted, passed as `none`, or not
rheo-context-shaped.

**Detect a rheo build before calling `rheo-context()`** rather than letting
pure native `typst compile` hard-error on an unbound variable:

```typ
#let ctx = if "rheo-context" in sys.inputs { rheo-context() } else {
  panic("@rookery/<pkg>: compile this project with Rheo (https://rheo.ohrg.org), not native Typst.")
}
```

`sys.inputs` is global to the bundle compile, so it is readable even where
the per-vertebra `rheo-context()` binding is not — this gives a native-Typst
build the friendly panic message instead of Typst's own
`unknown variable: rheo-context`. Still true, and still worth the warning:
**any in-file fallback binding of `rheo-context` clobbers rheo's real
injection.** An `#import "@rookery/<pkg>": rheo-context` sentinel, or a
top-level `#let rheo-context = ...`, both shadow the injected value under
rheo (the injection is prepended, so a later import/let wins). So do NOT
ship a package-level `rheo-context` fallback binding — it breaks the rheo
build; use the `sys.inputs` guard above instead.

### Pattern B — packages that work without rheo: feature-detect

A package that doesn't need the CURRENT FILE's handle — only the shared
spine-wide data, or nothing rheo-specific at all — should instead detect
rheo's presence rather than require it. This is the pattern for a package
whose primary supported mode is running under plain `typst compile` with no
rheo present at all.

- Shared spine data (title, spine tree, etc.) is reachable from ANY scope via
  `sys.inputs`, not just the injected per-file binding:

  ```typ
  #let rheo-context() = sys.inputs.at("rheo-context", default: (spine-flat: ()))
  ```

  Falls back to an empty/absent spine when built without rheo — no assert,
  no error, because running without rheo is the primary supported mode for
  this kind of package. For the exact keys `sys.inputs.rheo-context` carries
  and their stability, see rheo core's `docs/contract.md` rather than
  re-deriving the field list here.
  **`sys.inputs.rheo-context` carries no `handle`** (it is bundle-global,
  not per-file) — a package needing the CURRENT file's own handle still
  needs Pattern A's `rheo-context()` or `state("rheo-handle")` below.
- The CURRENT OUTPUT PAGE's own handle (if needed) is `state("rheo-handle")`,
  which rheo publishes per page in `rheo-page-init` (rheo core's
  `crates/core/src/typ/rheo.typ`; the checkout is at `/home/lox/code/_tangled/fcl.ohrg.org/rheo`
  on this machine) — readable from package scope without any `ctx:`
  parameter.
- `@rookery/core` uses this pattern throughout and takes NO `ctx` parameter at
  all: see `_rheo-ctx()` and `_target()` helpers in `packages/core/src/base.typ`.

DO NOT assert or panic when rheo is absent under this pattern — that's
Pattern A's job for packages that genuinely can't function without rheo.
Pick the pattern by whether the package's primary mode is "always under
rheo" (A) or "works standalone, rheo optionally enhances it" (B).

## Pure-Typst packages

`core`, `timeline`, `bibtex`, `cfps`, `courses` and `events` are pure Typst
(+ CSS) — no `package.json`, no `pnpm-lock.yaml`, no build step at all:
`typst.toml`'s `entrypoint` and `css_stylesheet` point straight at `src/` — editing `src/`
takes effect immediately, nothing to rebuild or forget to re-run.

`search`, `todos`, `slipshow` and `pinboard` are ORDINARY built packages —
`package.json` + vite. `search` shares core's name-space and hard-imports it, and is
nonetheless built because search is only worth having with JavaScript; core
ships none. Splitting kept that true instead of trading it away.

The built shape is narrower than "everything lives in `dist/`", though: a
built package's `entrypoint` and `css_stylesheet` point at `src/` — vite only
copies those files into `dist/` byte-identically, so the manifest names the
originals — and `dist/` holds ONLY the built JavaScript bundle
(`dist/lib.js`). Each also declares a `[tool.rheo.source.html]` block listing
its unbundled `src/*.js` files as ES modules, dependency-first, for when the
package is resolved from a git ref rather than a release: see
`rheo-packages`' `rheo-packages-prerelease-coords` decision record for why
that split exists. This is what lets a package be consumed straight off a
git ref with no build step at all: `src/` is checked in and carries a
working entrypoint, stylesheet AND (via the source block) JavaScript on its
own; only the optimized bundle is genuinely missing outside a release.

`.tangled/scripts/release-package.sh` (run by the `publish-packages` workflow)
handles two cases per package: a `package.json` present means
`pnpm install && pnpm run build`; its absence means no build step at all. The
release archive step tars `src/` always, and ADDS `dist/` on top of it when the
build produced one — so `core`/`timeline`/`bibtex`/`cfps`/`courses`/`events` ship their
`src/` directly, and `search`/`todos`/`slipshow`/`pinboard` ship both `src/`
(entrypoint, stylesheet, source-mode scripts) and `dist/` (the optimized JS
bundle).

`packages/courses/import/` sits inside `packages/courses/`, beside its `src/`,
and is an unversioned Rust workspace (the registrar importer), not package
source. It has no `typst.toml` of its own, so `check-versions` ignores it.

## Kinds: one schema.json per package

Every idea serializes to one JSON shape, `packages/core/schema.json`. A package
that defines a kind of note (or a tag others reuse) ships its own
`packages/<pkg>/schema.json`, JSON Schema 2020-12, with `$id`
`https://tangled.org/fcl.ohrg.org/rookery/<pkg>/<version>/schema.json`.
- A kind is `$defs/<kind>`, constraining TAGS only (and `data` only if it owns
  it), listed in `x-rookery.kinds` as `{tag, standard?}`. It never `$ref`s core.
- Kinds compose on one idea by `allOf` over core plus each kind; a cfp is also a todo.
- Tags are the primitive, namespaced per kind (`todo-*`, `cfp-*`, `course-*`);
  `data` is only for nested payload, owned by at most one kind per idea.
- `src/kind.typ` holds `#let _SCHEMA = json("../schema.json")` and
  `#let X-KIND = kind(_SCHEMA, "x")` (core's `kind`); the constructor passes it
  to `#idea(kind: ..)`, which records `kinds` on every `ideas()` row.
- A kind maps to an open standard through its `standard` converter (todo to
  JSCalendar Task, event to Event, citation to CSL-JSON), never by renaming tags.
- `just validate-schemas` checks every newest `schema.json`, `test/fixtures/*.json` and `test/events.typ`.

## Cross-package data without an import: the beacon protocol

A package can contribute data to another package it has no import
relationship with, in either direction, by emitting a `#metadata((..))
<label>` beacon and letting the other side `query()` for it back. `core`'s
own cross-vertebra beacons (`<rheo-meta:<handle>>`) rely on the same fact:
rheo compiles a whole project in one `typst::compile` pass, so a `query()`
at bundle root sees a beacon from any vertebra. `@rheo/feeds` in
`rheo-packages` carries a second, fuller worked example of this pattern
(`<feeds:item>`) alongside the accessor-call alternative, if a template for
either is useful here.

This is the FALLBACK, not the first thing to reach for. Where the data
already has a synchronous accessor — a function you can call directly, the
way `core`'s `ideas()` hands back every note as a plain array — call it
directly instead, with a small function reshaping its output for the
consumer and no beacon or `query()` involved.
