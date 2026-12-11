---
id: rookery-rookery-versioning-graph-a87e4e9e
short-id: a87
title: rookery versioning graph
created-at: 2026-12-10T21:45:57+01:00
priority: 3
labels:
- release-tangled
- human
deps: []
closed: true
closed-at: 2026-12-11T09:54:20+01:00
---
# Works out a versioning dependency graph for rookery's packages

Rookery's packages pin each other by exact version, and nothing decides how those pins move together.
Every package except `core` imports `@rookery/core:0.1.1`, and several import siblings as well. `todos`,
for example, pins core, timeline, search and slipshow, all at 0.1.1. `just bump PKG OLD NEW` cuts a new
frozen directory for one package and only *prints* the sibling pins that would need moving. So a core
release leaves every dependent on the old core until each is bumped by hand, in the right order, and
nothing says what that order is or which versions go out together. This has to be settled before the
first release from Tangled (see the release bird that depends on this one). Otherwise 0.1.1 ships as a
set of pins chosen by accident.

## Solution

A written versioning policy for rookery, in `CLAUDE.md` (and the docs site if you want it public). It says
how a package's version relates to the versions of the siblings it imports, and what a change to one
package obliges of its dependents. It also covers the tooling that policy implies, either filed as
agent birds or done here if it is small.

## Method

**The graph today** (from `src/` and `typst.toml` of each package's newest version dir; every pin is
exact, and every pinned version exists in the tree):

| package | imports |
|---|---|
| core | — (0.1.0 and 0.1.1 both present; 0.1.0 is frozen and only the rookery.ohrg.org docs use it) |
| timeline, bibtex | core |
| search, slipshow, pinboard | core, `@rheo/rehydrate:0.1.0` |
| meetings | core, timeline |
| cfps | core, timeline, todos |
| todos | core, timeline, search, slipshow, `@rheo/rehydrate:0.1.0` |

Readmes, demos and slipshow's examples add soft edges: bibtex→timeline, todos→slipshow,
slipshow→search, timeline→search, and slipshow examples→todos/search. They don't ship, but `check`
compiles them. To reproduce: `rg -o '@rookery/[a-z]+:[0-9.]+' */0.1.1/src */0.1.1/typst.toml | sort -u`.

**Tooling that exists:** `just bump` (Justfile, recipe `bump`, ~line 142) copies a version dir and prints
sibling pins. It also seds `.github/workflows/check.yml`, which the Tangled port (infra bird
`infra-rookery-spindle-check-and-publish`) makes moot. `just check-versions` (~line 37) checks that the
literal `@rookery/pkg:ver` specs resolve. Local dev symlinks into `~/.cache/typst/packages/rookery/`
(CLAUDE.md ~117-128).

**Outside consumers pinned to 0.1.1:** bower (`src/emit.rs` `ROOKERY_IMPORT`/`SEARCH_IMPORT`, its
emit snapshots, and `packages/docsite/0.1.0`), and waterline (`rookery/_lib/*.typ` and
`sites/maths.ohrg.org`). rookery.ohrg.org's docs still import `core:0.1.0`. Whatever the policy says about
version numbers is what these consumers will have to follow.

**Open decisions:**
- **Lockstep or independent.** Decide whether all packages share one version and release as a set
  (simple pins, one number to cite, but a release for packages that didn't change), or each package is
  versioned on its own with dependents bumped when a dependency changes (fewer releases, but a
  cascade to manage).
- **What a dependency bump obliges.** With independent versions, decide whether a new core forces a new
  version of every dependent (a patch bump that only moves the pin), or dependents may stay on the old
  core until they need the new one. Typst can load two versions of core in one document, so the
  question is whether `idea` and friends from two cores can meet, which is a correctness question for
  rookery's types and not only taste.
- **Semver meaning.** Decide what a minor and a patch mean for a Typst package here: changed output, a
  changed `#idea` signature, a new flag.
- **Tooling.** Decide whether `just bump` should rewrite dependents' pins and cut their new dirs in
  topological order (a cascade), or keep printing them. Also whether `check-versions` should enforce
  the policy (e.g. "no two versions of core in one package's closure").
- **`@rheo/rehydrate`.** Decide whether rookery treats it as an external pin outside the policy.

**Not in scope:** the Tangled move and the publish workflow (infra birds `infra-move-rookery-to-tangled`
and `infra-rookery-spindle-check-and-publish`), and cutting the release (the release bird).

**Done when:** the policy is written down in `CLAUDE.md`, any tooling change is filed as birds or done,
and `just check-versions` and `just check` pass.