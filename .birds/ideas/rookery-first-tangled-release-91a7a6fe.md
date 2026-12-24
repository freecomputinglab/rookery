---
id: rookery-first-tangled-release-91a7a6fe
short-id: 91a
title: first tangled release
created-at: 2026-12-10T21:45:57+01:00
priority: 3
labels:
- release-tangled
- human
deps:
- blocked-by:rookery-rookery-versioning-graph-a87e4e9e
closed: true
closed-at: 2026-12-11T11:36:17+01:00
---
# Releases rookery's first versions from Tangled

No rookery package version is available from the new release host yet, and the versions bower and
other consuming projects import (`@rookery/core:0.1.1`, `@rookery/search:0.1.1`, and timeline, slipshow and bibtex
0.1.1) are only on rookery's `dev` branch. A project that fetches rookery from `main`, which is the
default for `bower build` and `bower lsp`, fails at its first import. 0.1.1 is deliberately not going to
`main` on GitHub. It ships from Tangled, once rookery has moved there and the versioning policy says
which versions go out together.

## Solution

Each package version the policy calls for is published to
`https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/<name>-<version>/<name>-<version>.tar.gz`.
Consumers can then select it with `[packages.rookery] releases = "fcl.ohrg.org/rookery"` in `rheo.toml`.

**Decided (2026-12-11):** every package restarts at **0.2.0** on Tangled, core included. The versioning bird
renames each `0.1.1/` to `0.2.0/` and declares version ranges in `[tool.rookery.requires]`. GitHub stays as it is
and nothing more is pushed there. Only `main` exists on Tangled. A release is cut by pushing a
`<name>-<version>` tag (e.g. `core-0.2.0`), as rheo does with `vX.Y.Z`. So this bird pushes one tag per package
at 0.2.0, once the spindle's tag-triggered publish workflow exists. bower and the other consumers then move their pins
from `0.1.1` to `0.2.0` with `releases = "fcl.ohrg.org/rookery"`.

**Blocked on rheo 0.7.0 (2026-12-11):** the docs and consumers select releases with
`releases = "fcl.ohrg.org/rookery"`, a shorthand only rheo 0.7.0 understands. The operator releases rheo 0.7.0
first. The nine `*-0.2.0` tags were created and then deleted unpushed. Recreate them on the commit where `check`
passes, after rheo 0.7.0 is out.

## Method

**Before this:** the rookery bird "Works out a versioning dependency graph for rookery's packages", plus
two birds in the infra repo (`/home/lox/code/_tangled/fcl.ohrg.org/infra`):
`infra-move-rookery-to-tangled-d6de589a` (P4, human, ready) and
`infra-rookery-spindle-check-and-publish-f71e4bec` (P2, blocked by the move). The spindle bird's
publish workflow is what uploads to R2: it runs on push to `main`, skips a key that already exists, and
can also be run by hand. bd can't express a dependency across repositories, so check those two are
retired in infra (`cd …/infra && bd status d && bd status f7`) before starting.

**What's in the tree** (newest version dir per package): core has `0.1.0` and `0.1.1`. Every other
package (bibtex, cfps, meetings, pinboard, search, slipshow, timeline, todos) has only `0.1.1`. No
non-core package has a `0.1.0` directory. Whether any 0.1.1 was ever published as a GitHub release
isn't recorded in the tree: `gh release list -R freecomputinglab/rookery` answers it.

**Context:** a release is what reaches `main` on Tangled, so `dev`'s 0.1.1 dirs land there through
whatever merge the move establishes. Every manifest's `repository` key still names
`https://github.com/freecomputinglab/rookery` (`rg -n '^repository' */*/typst.toml`). Decide whether that
moves to `https://tangled.org/fcl.ohrg.org/rookery` before the first Tangled release, since a release
freezes it.

**Open decisions:**
- **Which version the non-core packages start at.** The plan was "0.1.0 of the other packages", but they
  exist only as 0.1.1. Decide whether to renumber them to 0.1.0 before their first release (and re-pin
  their dependents and bower and the other consumers to match), or release them at 0.1.1 as they stand.
- **core 0.1.0.** Decide whether core 0.1.0 is published alongside 0.1.1 (rookery.ohrg.org's docs import
  it), or the docs move to 0.1.1 and 0.1.0 is never released from Tangled.
- **The `repository` key,** as above.

**Not in scope:** the move and the workflows (infra), and switching consumers to the new host
(rookery.ohrg.org's `rheo.toml` still names the GitHub repo and `branch = "dev"`; bower's default source
is rookery's GitHub `main`). File those once the URL is live.

**Done when:** `curl -sI` on each released package's URL above returns 200, and a scratch
rheo project with `releases = "fcl.ohrg.org/rookery"` compiles `#import "@rookery/core:<version>"`.