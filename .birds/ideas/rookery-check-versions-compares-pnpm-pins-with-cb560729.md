---
id: rookery-check-versions-compares-pnpm-pins-with-cb560729
short-id: cb
title: check-versions compares pnpm pins with the shell
created-at: 2026-12-23T18:51:36+01:00
priority: 0
labels:
- fix-nix-pnpm
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:55:07+01:00
---
## Goal

`just check-versions` fails when a newest JS package's `packageManager` pin differs from the devShell's pnpm. There are two hand-kept numbers today: the pin (`pnpm@12.9.0` in `search/0.2.2`, `todos/0.2.2`, `slipshow/0.2.2` and `pinboard/0.2.2` `package.json`) and nixpkgs' pnpm, which the devShells stop pnpm from overriding (`npm_config_manage_package_manager_versions = "false"`). The next nixpkgs bump would make them drift without anyone noticing.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. `check-versions` logic lives in `scripts/versions.py` (`rg -n '^def check' scripts/versions.py`).

## Steps

1. In `check()`, for each package's newest dir that has a `package.json` with a `packageManager` field, compare its `pnpm@<v>` with `pnpm --version` (run via `subprocess`. If `pnpm` is not on PATH, print a one-line skip notice rather than fail).
2. A mismatch is an error naming the file, the pinned version and the shell's version, with the fix: "set packageManager to pnpm@<shell> and run pnpm install".
3. Older version dirs are released history: skip them.

## Touches

Touches: scripts/versions.py

## Done when

`just check-versions` passes in the devShell. Temporarily setting one newest `packageManager` to `pnpm@1.0.0` makes it fail with the message from step 2 (revert after).