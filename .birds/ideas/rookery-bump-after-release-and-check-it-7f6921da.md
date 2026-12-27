---
id: rookery-bump-after-release-and-check-it-7f6921da
short-id: 7f
title: Bump after release and check it
created-at: 2026-12-27T10:50:53+01:00
priority: 2
labels:
- refactor-flat-packages
deps:
- blocked-by:rookery-bump-package-versions-in-place-65598ae8
closed: true
closed-at: 2026-12-27T16:35:51+01:00
---
Makes "released means bump immediately" part of the release flow, and checks it. The repo keeps one flat directory per package (`packages/<name>/`, version declared in its `typst.toml`). A version counts as released once its tag `<name>-<version>` is pushed and the `publish-packages` workflow uploads `https://releases.ohrg.org/tangled/fcl.ohrg.org/rookery/<tag>/<tag>.tar.gz`. From that moment the in-tree version must move to the next patch, or later edits would ship under a version number that's already published.

All paths are relative to the repo root.

## Background

- `just tag-release TAG...` runs `scripts/tag-release.sh`: it tags `main@origin` (or `--rev`), checks manifests, existing tags and releases, asks before pushing, and supports `--dry-run`. Its `released()` helper (`rg -n '^released\(\)' scripts/tag-release.sh`) HEAD-requests the tarball URL.
- `just bump PKG [--minor]` (added by the bird this one depends on) moves a package to its next patch (or minor) in place, rewriting pins.

## Steps

1. Root `Justfile`: add a `release *TAGS` recipe that runs `scripts/tag-release.sh {{TAGS}}` and then, only if that exited 0 AND did not run with `--dry-run`, runs `just bump <name>` for each tag's `<name>` (strip `-<version>`). It ends by printing a reminder that the bump is a working-copy change to describe and push. tag-release can also exit 0 after the operator declines the push prompt. Detect that by checking the tag exists on the remote (`git ls-remote --tags origin refs/tags/<tag>`, the same lookup tag-release.sh uses: `rg -n 'ls-remote' scripts/tag-release.sh`), and skip the bump for an unpushed tag with a message. Comment the recipe briefly: a release tags `main@origin`, which is the commit BEFORE the bump, so the tag and the bump never conflict.
2. Add a `check-unreleased` recipe (bash, `grep`/`sed`/`curl` only, no `rg`): for each `packages/*/typst.toml`, read name and version, HEAD-request the tarball URL above, and fail listing every package whose in-tree version is already released, with the fix `just bump <name>`. Network errors (curl exit ≠ 0 with no HTTP code) fail loudly rather than pass.
3. Both CI workflows, `.tangled/workflows/check.yml` and `check-nixery.yml`: add a step `In-tree versions are unreleased` running `just check-unreleased`, directly after the step `Package specs agree with their manifests` (`rg -n 'Package specs agree' .tangled/workflows`), copying that step's shape (same PATH export line).

## Non-goals

- Do not push, tag or release anything, and do not run `just release` without `--dry-run`.
- Do not edit `CLAUDE.md`.

## VERIFY

1. `just check-unreleased` passes on the current tree (the in-tree versions are unreleased). If it fails, report which package is released-but-unbumped rather than bumping it.
2. In a throwaway copy (`tmp=$(mktemp -d); cp -r . "$tmp/r"; cd "$tmp/r"`), set `packages/core/typst.toml`'s version to `0.2.1` (released) and confirm `just check-unreleased` fails naming core.
3. `just release --dry-run core-<current core version>` runs tag-release's checks and performs no bump (`grep '^version' packages/core/typst.toml` unchanged).
4. `rg -c 'check-unreleased' .tangled/workflows` shows one hit per workflow.

Touches: Justfile, .tangled/workflows/check.yml, .tangled/workflows/check-nixery.yml