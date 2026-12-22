{
  description = "simple paint application written for X";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake {inherit inputs;} {
      systems = ["x86_64-linux" "aarch64-linux" "riscv64-linux"];

      perSystem = {
        pkgs,
        self',
        ...
      }: {
        packages = rec {
          default = xpaint;
          xpaint = let
            inherit (builtins) head match readFile;

            version = head (
              pkgs.lib.findFirst (result: result != null)
              (throw "flake.nix: no VERSION definition found in Makefile")
              (map (line: match "[[:space:]]*VERSION[[:space:]]*=[[:space:]]*([^[:space:]]+).*" line)
                (pkgs.lib.splitString "\n" (readFile ./Makefile)))
            );
          in
            pkgs.stdenv.mkDerivation {
              pname = "xpaint";
              inherit version;
              src = pkgs.lib.cleanSource ./.;

              nativeBuildInputs = [pkgs.pkg-config];

              buildInputs = [
                pkgs.libx11
                pkgs.libxft
                pkgs.libxext
                pkgs.systemdLibs
              ];

              buildPhase = "make xpaint";
              installPhase = "make PREFIX=$out install";

              meta = {
                description = "simple paint application written for X";
                homepage = "https://github.com/Familex/xpaint";
                license = pkgs.lib.licenses.mit;
                mainProgram = "xpaint";
              };
            };
        };

        devShells = let
          default = self'.packages.default.overrideAttrs (_final: prev: {
            nativeBuildInputs =
              prev.nativeBuildInputs
              ++ [
                pkgs.util-linux
                pkgs.clang-tools
                pkgs.bear
              ];
          });
        in {
          inherit default;

          debug = default.overrideAttrs (_final: prev: {
            nativeBuildInputs =
              prev.nativeBuildInputs
              ++ [
                pkgs.cargo-flamegraph
                pkgs.heaptrack
                pkgs.gdb
                pkgs.d-spy
              ];
          });
        };

        formatter = pkgs.alejandra;
      };
    };
}
