---
id: rookery-pin-ci-to-a-rheo-that-resolves-flat-dirs-e9438650
short-id: e9
title: Pin CI to a rheo that resolves flat dirs
created-at: 2026-12-27T10:50:53+01:00
priority: 2
labels:
- refactor-flat-packages
- human
deps:
- blocked-by:rookery-generate-the-rookery-namespace-view-7129f7d2
- blocked-by:rookery-run-ci-on-rheo-0-7-1-e69163b0
closed: false
---
The flat `packages/<name>/` layout can't land until rheo resolves it. A `[packages.rookery] path = "..."` table, which every demo, test project, example and the site use, makes rheo look for `<path>/<name>/<version>/`. A project reading this repo by git ref (`subdir = "packages"`) does the same. Two rheo birds add the flat lookup with the Typst layout kept as first choice: `rh-resolve-flat-package-dirs-05e43a95` (path and git-ref sources) and `rh-flat-dirs-in-the-package-path-view-8ecd36a5` (the tinymist package-path view). They live in the rheo repo's own birds, so no `bd` dependency can point at them from here.

## Solution

A rheo release containing both changes exists at releases.ohrg.org. Both CI workflows here install it, with URL and sha256 pinned like the existing rheo step. Your local rheo is at least that version.

## Method

**Where.** `.tangled/workflows/check.yml` and `check-nixery.yml`, step `Install rheo 0.7.x (the floor the demo projects need)`. Bird `rookery-run-ci-on-rheo-0-7-1-e69163b0` moves it to 0.7.1, and this repeats that edit for the new version: step name, URL, `sha256=` (hash the asset with `curl -fsSL <url> | sha256sum`), the `Digest of the v…` comment and `# must print: rheo …`. Add one sentence to the long comment above the step, which lists each rheo feature's floor version: the flat `packages/<name>/` layout needs this release.

**Context.** Release rheo the way you usually do. This bird only consumes the release. The flatten bird depends on this one.

**Open decisions.**
- Whether to raise the `version = "..."` floor in the in-repo `rheo.toml` files, or a package's `[tool.rheo] min_version` (core declares `0.6.2`), to the new release. Nothing enforces it for path-resolved demos, but a project copying an example out would benefit.

**Done when.** `rg -n 'rheo/v' .tangled/workflows` shows the new version in both files with a digest that matches the asset. `rheo --version` locally prints it.

## Decision

Decided 2026-12-27:
- Raise the floors to the new flat-dirs rheo release: `version = "..."` in every in-repo `rheo.toml` (examples, demos/tests, site) and core's `[tool.rheo] min_version`. If that changes core's manifest, check whether it needs a version bump under the repo's versioning rules.