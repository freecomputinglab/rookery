---
id: rookery-all-workflows-use-the-locked-nixpkgs-6ba91049
short-id: 6b
title: All workflows use the locked nixpkgs
created-at: 2026-12-23T18:57:26+01:00
priority: 3
labels:
- fix-nix-pnpm
- austringer
deps: []
closed: true
closed-at: 2026-12-23T18:57:53+01:00
---
## Goal

Every Tangled workflow builds with tools from this repo's `flake.lock` nixpkgs revision, not the image's or the registry's moving nixpkgs:

- `.tangled/workflows/publish-packages.yml` gets pnpm the way `check.yml` now does.
- The rheo patchelf steps in `check.yml` and `check-nixery.yml` use the locked revision.

Why it matters:

- `publish-packages.yml` runs `.tangled/scripts/release-package.sh` on a tag push, and that script runs `pnpm install && pnpm run build` for the four JS packages. It takes `pnpm` from `dependencies:` (the microvm image's nixpkgs). The newest packages pin `pnpm@12.9.0` and have lockfiles written by pnpm 12.9.0, so a different image pnpm can break a release.
- The patchelf step builds `glibc`, `openssl`, `stdenv.cc.cc.lib` and `patchelf` from `nixpkgs#...`, which is the registry's nixpkgs, so CI can change under an unchanged repo.

Repo: `/home/lox/code/_tangled/fcl.ohrg.org/rookery`.

The pattern to copy is the step "Install pnpm from the flake.lock nixpkgs" in `.tangled/workflows/check.yml` (`rg -n 'Install pnpm from the flake.lock' .tangled/workflows/check.yml`), and how later steps put `$PWD/pnpm-bin` first on `PATH`.

## Steps

1. `publish-packages.yml`: add the same pnpm step before the step that runs `release-package.sh`. Put `pnpm-bin` first on `PATH` in every later step that runs pnpm. Remove `pnpm` from `dependencies:` and add `jq` if it is missing. Update the header comment, as `check.yml`'s does.
2. In the rheo patchelf step of both `check.yml` and `check-nixery.yml` (`rg -n 'nix build --no-link --print-out-paths "nixpkgs#|nix run nixpkgs#patchelf' .tangled/workflows`), replace `nixpkgs#` with the locked flake ref, `github:$(jq -r '.nodes.nixpkgs.locked | "\(.owner)/\(.repo)/\(.rev)"' flake.lock)#`. Compute it once per step into a variable.
3. Validate that all three YAML files parse (`nix shell nixpkgs#yq-go -c yq . <file>`). Run the rewritten `nix build` commands from step 2 locally and confirm each prints a store path.

## Touches

Touches: .tangled/workflows/publish-packages.yml, .tangled/workflows/check.yml, .tangled/workflows/check-nixery.yml

## Done when

Step 3 passes, and `rg -n '"nixpkgs#|nixpkgs#patchelf' .tangled/workflows` prints nothing. The operator confirms on the next push and the next tag that CI and the release are green.