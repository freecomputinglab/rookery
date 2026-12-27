{
  description = "rookery-search - fuzzy search over @rookery/core notes";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };
      in
      {
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            nodejs
            pnpm
          ];
          # The manifests pin "packageManager": pnpm 12.9.0, and the shell's pnpm
          # must match it. Otherwise pnpm downloads that exact release and
          # re-executes it, and that generic binary cannot run on NixOS.
          npm_config_manage_package_manager_versions = "false";
        };
      });
}
