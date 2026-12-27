---
id: rookery-pin-ci-to-a-rheo-that-resolves-flat-dirs-e9438650
short-id: e9
title: Point in-repo rheo projects at the namespace view
created-at: 2026-12-27T10:50:53+01:00
priority: 2
labels:
- refactor-flat-packages
deps:
- blocked-by:rookery-generate-the-rookery-namespace-view-7129f7d2
- blocked-by:rookery-run-ci-on-rheo-0-7-1-e69163b0
closed: true
closed-at: 2026-12-27T16:24:10+01:00
---
Every in-repo rheo project reads `@rookery` from the checkout through `[packages.rookery] path = "…"`, and rheo resolves a path source as `<path>/<name>/<version>/`. Today `path` points at `packages/`, which only has that shape while the repo keeps one subdirectory per version. The repo is moving to a flat `packages/<name>/` layout, and rheo 0.7.1 (what CI pins and what is installed locally) cannot read it. Instead of waiting for a rheo release, point the projects at the generated namespace view: `scripts/namespace-view.sh` (re)builds `.namespace/rookery/<name>/<version>` symlinks from each package's manifest, in the shape rheo 0.7.1 already resolves, whichever layout `packages/` has. CI's `Resolve the @rookery namespace from this checkout` step, `just link-cache` and `scripts/scratch-cache.sh` already run it.

## Solution

Every in-repo `rheo.toml` with a `[packages.rookery] path` points at `.namespace/rookery` (relative, as now) instead of `packages/`, and every recipe that runs rheo on one of those projects runs `scripts/namespace-view.sh` first, so the view exists and names current versions. rheo stays at 0.7.1 in CI; no `version =` floor or `min_version` changes.

Touches: every `rheo.toml` with `path =` (59 under `packages/*/*/{demo,test,examples}/…`, plus `site/`, `example/`, `examples/rfd`, `examples/research`, `examples/project`), the Justfiles that run `rheo` for those projects, `CLAUDE.md` (the "Local development against a live rheo project" section and the intro sentence about `path = "<checkout>/packages"`)

## Method

1. List the sites: `rg -n '^path = ' --glob rheo.toml .`. Each value resolves to `packages/`, so replace its final hop with a climb to the repo root plus `.namespace/rookery`:
   - `"../../../.."` (projects at `packages/<pkg>/<ver>/<dir>/<proj>/`) becomes `"../../../../../.namespace/rookery"`;
   - `"../../packages"` (`examples/<x>/`) becomes `"../../.namespace/rookery"`;
   - `"../packages"` (`site/`, `example/`) becomes `"../.namespace/rookery"`.
   Confirm one of each with `realpath <project-dir>/<new-path>` after running `scripts/namespace-view.sh`. Old version dirs (`packages/*/0.2.0/…`) are included: the view links every version present.
2. Recipes: find every Justfile recipe that invokes `rheo compile`/`rheo watch` on a path-source project (`rg -n 'rheo (compile|watch)' --glob Justfile .`, plus `check.sh` scripts that call rheo). Before the rheo call, run the view script by a path relative to that Justfile (`<climb>/scripts/namespace-view.sh >/dev/null`). Where a Justfile already calls `scratch-cache.sh` (which runs the view), nothing more is needed. The root `just example X {serve|compile}` recipe, if present, may run it once before delegating.
3. CI: the workflows already run the view before any build; confirm with `rg -n 'namespace-view' .tangled/workflows` and change nothing there unless a project build step runs before it.
4. `CLAUDE.md`: in the intro, a project reading a checkout sets `path = "<checkout>/.namespace/rookery"` after running `scripts/namespace-view.sh` (state that the view must be regenerated after a version change). Update "Local development against a live rheo project" to match. Describe the present only (repo comment style).
5. Leave `example/` alone if it no longer exists (another change deletes it), and do not create `examples/teaching`.

**Done when.** `rg -n '^path = ' --glob rheo.toml . | rg -v namespace/rookery` prints nothing. `rm -rf .namespace && cd examples/research && just build` passes (the recipe regenerates the view; search and slipshow need `just build` in their newest dirs first). `cd packages/core/<newest>/test/rheo && just check` passes after `rm -rf .namespace`. `just check-versions` passes.