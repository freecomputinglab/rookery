---
id: rookery-describe-the-flat-layout-in-claude-md-3bf05b36
short-id: 3bf
title: Describe the flat layout in CLAUDE.md
created-at: 2026-12-27T10:50:53+01:00
priority: 2
labels:
- refactor-flat-packages
deps:
- blocked-by:rookery-bump-after-release-and-check-it-7f6921da
closed: true
closed-at: 2026-12-27T16:37:19+01:00
---
Rewrites `CLAUDE.md`'s description of the package layout and release process to match the flat layout. Each package is one directory, `packages/<name>/`, holding only its current source. Its version is what `typst.toml` declares. Older versions exist only as tarballs at releases.ohrg.org. Releasing is `just release <name>-<version>`, which tags and then bumps the package to its next patch. A breaking change is `just bump <name> --minor`. `just check-unreleased` (in CI) fails if an in-tree version is already released.

All paths are relative to the repo root. Only `CLAUDE.md` changes. Follow its own "Comment style" spirit: describe the present, with no history ("used to", "moved from", "no longer").

## Steps

Find each passage with the `rg` given, then rewrite it to state the facts above. Keep everything else in the file as it is.

1. **Intro**: `rg -n 'Each package lives in' CLAUDE.md`. Now `packages/<name>/` (e.g. `packages/search/`). Keep the sentences about `subdir = "packages"` / `path = "<checkout>/packages"`, and add that rheo resolves a flat `<name>/` directory holding the requested version (rheo's own Typst-layout lookup `<name>/<version>/` still comes first). Rewrite the file:line pointers in the graph paragraphs (e.g. `src/skin.typ:19-20`); they are package-relative already, so just check that each named package-relative file still exists.
2. **Versioning**: `rg -n '^## Versioning' CLAUDE.md`. Rewrite the bullets:
   - Drop the paragraph listing which release each package reached ("The first Tangled release put every package at 0.2.0…") and the `packages/core/0.1.0` frozen-history bullet.
   - Keep the semver-while-0.x and `[tool.rookery.requires]` range bullets, but say the exact pin in `src/` is always the in-tree version.
   - Replace the `just bump PKG OLD NEW` cascade bullet with: `just bump PKG` moves to the next patch in place, rewriting every `@rookery/PKG:` pin in the repo; `just bump PKG --minor` is the breaking-change bump and also moves dependents' ranges; no cascade, because in-tree versions are always unreleased.
   - Update the `just check-versions` bullet (each spec names the version its package's manifest declares; `site/` and `examples/` are checked as consumers) and add `just check-unreleased`.
   - Release steps: `just release <name>-<version> [...]` (tags `main@origin`, asks before pushing, then bumps each released package to its next patch), then describe and push the bump. Keep the `publish-packages` workflow and the "check the URL returns 200" steps, with the manifest path `packages/<name>/typst.toml`.
3. **Build**: `rg -n 'cd packages/<name>/<version>' CLAUDE.md` becomes `cd packages/<name>`.
4. **Local development**: `rg -n '^## Local development' CLAUDE.md`. `just link-cache` now links the cache's `rookery` namespace at `.namespace/rookery`, a view `scripts/namespace-view.sh` generates from the manifests (`<name>/<version>` symlinks to `packages/<name>`). Re-run it after a bump. Replace the manual per-version `ln -s "$PWD/packages/<pkg>/<version>" …` recipe with the per-package equivalent under that view, or drop it if `link-cache` covers the case. Fix the `ls -la ~/.cache/typst/packages/rookery/<pkg>/` guidance to match.
5. **Pattern B pointer** `rg -n 'packages/core/[0-9.]+/src/base.typ' CLAUDE.md` becomes `packages/core/src/base.typ`. Also fix the rheo checkout path in that section: it says `/home/lox/code/_fcl/rheo`, but the checkout is at `/home/lox/code/_tangled/fcl.ohrg.org/rheo`.
6. **Pure-Typst packages / Kinds**: `rg -n 'packages/courses/import/|packages/<pkg>/<version>/schema.json|packages/core/<version>/schema.json' CLAUDE.md`. Paths become `packages/<pkg>/schema.json` etc. The `$id` URL pattern `https://tangled.org/fcl.ohrg.org/rookery/<pkg>/<version>/schema.json` stays as written (it is an identifier).
7. Mention `packages/readme.md` in the intro, as where the dependency tree is drawn, if that file exists.

## Non-goals

- No edits outside `CLAUDE.md`. Do not restructure sections that aren't about layout, versions or releases.

## VERIFY

1. `rg -n '<version>/' CLAUDE.md` prints only the schema `$id` URL pattern.
2. `rg -n 'just bump PKG OLD NEW|0\.1\.0. is frozen|_fcl/rheo' CLAUDE.md` prints nothing.
3. `rg -n 'just release|check-unreleased|namespace-view' CLAUDE.md` finds each at least once.
4. Every `just <recipe>` that CLAUDE.md names exists: `for r in $(rg -o 'just [a-z-]+' CLAUDE.md | awk '{print $2}' | sort -u); do just --summary | tr ' ' '\n' | grep -qx "$r" || echo "missing $r"; done` prints nothing.

Touches: CLAUDE.md