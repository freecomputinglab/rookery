---
id: rookery-per-package-devshells-install-with-pnpm-d231e3f2
short-id: d2
title: Per-package devShells install with pnpm
created-at: 2026-12-26T19:59:50+01:00
priority: 2
labels:
- austringer
- perf-search-keystroke
deps: []
closed: true
closed-at: 2026-12-26T20:01:39+01:00
---
## Goal

`pnpm install` works inside `nix develop` in `packages/search/0.2.3` and `packages/slipshow/0.2.3`. Today it crashes, so a fresh checkout or flight has no `node_modules` and 15 of search's 17 `*.test.mjs` files fail with `Cannot find package 'linkedom'`.

## Background (checked)

- Every newest `package.json` pins `"packageManager": "pnpm@12.9.0"` (`rg -n packageManager packages/search/0.2.3/package.json`).
- The repo-root devShell already provides pnpm 12.9.0 (`pnpm --version` at the repo root prints `12.9.0`).
- `packages/search/0.2.3/flake.nix` and `packages/slipshow/0.2.3/flake.nix` each have their own devShell with `pnpm` from their own `flake.lock`. In search's shell, `pnpm` is 11.25.0 (`nix develop -c sh -c 'readlink -f $(command -v pnpm)'` gives `.../pnpm-11.25.0/...`). It ignores `npm_config_manage_package_manager_versions = "false"`, re-executes the pinned 12.9.0 from the pnpm store, and node fails on that ELF file with `SyntaxError: Invalid or unexpected token`.
- Both flakes carry a stale comment saying the manifests pin "pnpm 10".

Touches: packages/search/0.2.3/flake.nix, packages/search/0.2.3/flake.lock, packages/slipshow/0.2.3/flake.nix, packages/slipshow/0.2.3/flake.lock

## Steps

1. In each of the two package dirs, run `nix flake update nixpkgs` (check `nix flake update --help` first). Then confirm `nix develop -c pnpm --version` prints `12.9.0` or newer within 12.x. If the update does not reach 12.9.0, make the package flake's `nixpkgs` input point at the same nixpkgs revision as the repo-root `flake.lock` instead, and say so in the report.
2. Fix the comment in each `flake.nix` so it says the manifests pin pnpm 12.9.0 and that the shell's pnpm must match it. Present tense, no history.
3. In `packages/search/0.2.3`, run `nix develop -c pnpm install --frozen-lockfile`, then `nix develop -c node --test test/*.test.mjs`. Every test must pass.

## Done when

`nix develop -c pnpm install --frozen-lockfile` succeeds in both package dirs and search's `node --test test/*.test.mjs` is green. `node_modules/` is gitignored, so `jj status` shows only the four Touches files.