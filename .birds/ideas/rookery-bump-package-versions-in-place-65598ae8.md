---
id: rookery-bump-package-versions-in-place-65598ae8
short-id: '655'
title: Bump package versions in place
created-at: 2026-12-27T10:50:53+01:00
priority: 2
labels:
- refactor-flat-packages
deps:
- blocked-by:rookery-flatten-packages-to-one-dir-each-c24a7b92
closed: true
closed-at: 2026-12-27T16:34:41+01:00
---
Adds an in-place version bump, `just bump PKG [--minor]`, for the flat `packages/<name>/` layout (one directory per package, holding only its current source; its version is what `packages/<name>/typst.toml` declares). After a release, a package moves straight to its next PATCH version. A breaking change is an explicit `--minor` bump. Nothing is released until a tag is pushed, so the in-tree version is always the next, unreleased one.

All paths are relative to the repo root.

## Background (true once the flatten has landed)

- Every package's current version is in `packages/<name>/typst.toml` (`version = "x.y.z"`).
- Cross-package and self imports are exact specs, `@rookery/<name>:<x.y.z>`, in `src/`, `.marrow.typ`, readmes, tests, `site/`, `examples/` (and the root `example/` while it exists). They always name the in-tree version: `just check-versions` enforces it.
- Each dependent declares a range per rookery import in `[tool.rookery.requires]`, e.g. `core = ">=0.2.0, <0.3.0"`. The policy (CLAUDE.md "Versioning"): semver while 0.x, a minor bump is breaking, and the default range for a dependency is `>=<current>, <0.(minor+1).0`.
- `scripts/versions.py` has `packages()`, `manifest()`, `requires()`, `text_files(d)`, the `SPEC` regex, `satisfies()` and `check()`. Its old cut-a-new-directory `bump` was removed by the flatten. `scripts/namespace-view.sh` regenerates `.namespace/rookery/<name>/<version>` links and must be re-run after any version change.

## Steps

1. In `scripts/versions.py`, add a `bump` subcommand: `versions.py bump PKG [--minor] [--dry-run]`.
   - Read PKG's current version `x.y.z`. The new version is `x.y.(z+1)` by default, or `x.(y+1).0` with `--minor`.
   - Rewrite `version = "x.y.z"` in `packages/PKG/typst.toml`.
   - Rewrite every `@rookery/PKG:x.y.z` to the new version in every tracked text file under `packages/`, `site/`, `examples/`, `example/` (if present) and `docs/`. Use `text_files()` (it already skips build output). Match the spec exactly, so `@rookery/PKG:x.y.z0` or another package's spec is never touched.
   - With `--minor` only: in every OTHER package's `[tool.rookery.requires]`, set the `PKG = "..."` line to `">=<new>, <0.<new minor + 1>.0"`. A patch bump never touches ranges, because the old range's upper bound still admits it. If the range doesn't admit the new patch version, fail and name the dependent.
   - Print one line per file changed (`--dry-run` prints them and writes nothing), then run `scripts/namespace-view.sh` (not under `--dry-run`).
   - No cascade: dependents are themselves unreleased in-tree versions, so a pin moving inside them needs no version bump of their own.
2. Root `Justfile`: add a `bump PKG *FLAGS` recipe running `python3 scripts/versions.py bump {{PKG}} {{FLAGS}}`, with a short comment: the default is the next patch (run after every release), `--minor` marks a breaking change and moves dependents' ranges, and `--dry-run` previews.
3. Make sure `just check-versions` passes straight after a bump of each kind (the pins and ranges it writes must satisfy `check()`).

## Non-goals

- Do not add tagging, release or network logic (a later bird wraps bump into the release flow).
- Do not edit `CLAUDE.md`.
- Do not leave a real bump applied in the tree.

## VERIFY

Run against a throwaway copy, so the flight's tree keeps its versions:
```
tmp=$(mktemp -d); cp -r . "$tmp/r"; cd "$tmp/r"
```
1. In the copy, `just bump search --dry-run` lists `packages/search/typst.toml` and the files pinning `@rookery/search:` (e.g. `packages/todos/src/table.typ`), and changes nothing (`just check-versions` still passes).
2. In the copy, `just bump search` then `grep -n '^version' packages/search/typst.toml` shows the next patch, and `just check-versions` passes.
3. In the copy, `just bump core --minor` then `grep -n '^core = ' packages/todos/typst.toml` shows the new range, and `just check-versions` passes.
4. Back in the flight, `just check-versions` passes and `grep -n '^version' packages/search/typst.toml` is unchanged.

Touches: scripts/versions.py, Justfile