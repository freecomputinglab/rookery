---
id: rookery-pin-newest-js-packages-to-the-shell-s-fa8adea8
short-id: fa8
title: Pin newest JS packages to the shell's pnpm
created-at: 2026-12-23T18:46:25+01:00
priority: 0
labels:
- fix-nix-pnpm
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:50:43+01:00
---
## Goal

The newest JS package dirs declare the pnpm they are actually built with. Each newest `package.json` pins `"packageManager": "pnpm@10.21.0"`, and the lockfiles were written by pnpm 10. The devShells provide pnpm 12.9.0 and tell it not to switch versions (`npm_config_manage_package_manager_versions = "false"` in the root `flake.nix`, `search/0.2.2/flake.nix` and `slipshow/0.2.2/flake.nix`). Builds work, because `pnpm install --frozen-lockfile` accepts the pnpm 10 lockfile, but the pin no longer says what runs.

This is a dependency-tooling change. It regenerates lockfiles, so the operator decides whether and when.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. Newest JS dirs: `search/0.2.2`, `todos/0.2.2`, `slipshow/0.2.2`, `pinboard/0.2.2`. Do not touch older dirs.

## Steps

1. In each newest dir set `"packageManager"` to the devShell's version (`nix develop "path:$PWD" -c pnpm --version`).
2. Run `nix develop "path:$PWD" -c bash -c 'cd <dir> && pnpm install'` (not frozen) to rewrite `pnpm-lock.yaml`. Review the diff: it should change the lockfile format and metadata only, not resolved versions. If resolved versions change, stop and report.
3. `just build` in each dir, and `(cd search/0.2.2/demo/rheo && just check)`.

## Touches

Touches: search/0.2.2/package.json, search/0.2.2/pnpm-lock.yaml, todos/0.2.2/package.json, todos/0.2.2/pnpm-lock.yaml, slipshow/0.2.2/package.json, slipshow/0.2.2/pnpm-lock.yaml, pinboard/0.2.2/package.json, pinboard/0.2.2/pnpm-lock.yaml

## Done when

`rg -n 'pnpm@10' */0.2.2/package.json` prints nothing, every `just build` exits 0, and the lockfile diffs carry no version changes.