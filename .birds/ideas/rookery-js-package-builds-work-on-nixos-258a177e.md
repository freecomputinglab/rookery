---
id: rookery-js-package-builds-work-on-nixos-258a177e
short-id: '25'
title: JS package builds work on NixOS
created-at: 2026-12-23T18:44:18+01:00
priority: 3
labels:
- fix-nix-pnpm
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:45:56+01:00
---
## Goal

`just build` works for the JS packages (`search`, `todos`, `slipshow`, `pinboard`) in their newest dirs on this NixOS machine, in the main checkout and inside a birds flight alike. Today it fails at `pnpm install` with "Could not start dynamically linked executable … https://nix.dev/permalink/stub-ld" (exit 127). That blocks every browser and demo check of those packages, including the verification of the harness timer fix in `test/browser/harness.mjs`.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`. NixOS: nothing installed globally. Read the `nixos-machine` skill if anything is "not found".

Cause (verified): the devShells give `pnpm` 12.9.0 from nixpkgs (root `flake.nix`, and `search/0.2.2/flake.nix` too: `rg -n pnpm flake.nix */*/flake.nix`). Each newest `package.json` pins `"packageManager": "pnpm@10.21.0"` (`rg -n packageManager */*/package.json`). pnpm honours that field by downloading pnpm 10.21.0 into `~/.local/share/pnpm` and re-executing it. That download is a generic dynamically linked binary, which NixOS cannot run.

## Steps

1. Read pnpm 12's own docs for the setting that stops it switching versions (`pnpm help`, or `pnpm config --help`. In pnpm 9.7 and later the key is `manage-package-manager-versions`, but confirm it for 12.x). Pick the narrowest place that every devShell applies:
   - (preferred) an env var set in the root `flake.nix` devShell, and in any package `flake.nix` with its own devShell (e.g. `npm_config_manage_package_manager_versions = "false";`, if pnpm 12 reads it from the environment), or
   - a repo-root `.npmrc` / `pnpm-workspace.yaml` setting, if pnpm reads that from each package dir.
   Do NOT edit the `packageManager` field in released (non-newest) dirs.
2. Re-enter the shell (`nix develop "path:$PWD" -c ...`) and run `cd search/0.2.2 && just build`. If pnpm 12 rejects the lockfile that pnpm 10 wrote, report the exact message and stop. Do not regenerate lockfiles in this bird.
3. With the build working, run the harness verify from the timer-fix change: `(cd search/0.2.2/demo/rheo && just check)`, then `time ROOKERY_BROWSER_ENGINES=chromium,firefox node search/0.2.2/test/browser/modal.mjs`. Expect two "ok", well under 20 s of real time. Report any engine that is unavailable rather than installing one.
4. Run `just build` in `todos/0.2.2`, `slipshow/0.2.2` and `pinboard/0.2.2` too.

## Touches

Touches: flake.nix, search/0.2.2/flake.nix, slipshow/0.2.2/flake.nix (if it has a devShell), .npmrc or pnpm-workspace.yaml (if that route is taken)

## Done when

`just build` exits 0 in all four newest JS package dirs, from both the main checkout and a flight, and step 3's browser check prints its "ok" lines quickly.