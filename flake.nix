{
  description = "fd-conduit font";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in {
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            nodejs_20
            ttfautohint
          ];

          # Runs automatically on `nix develop`
          shellHook = ''
            ROOT=$(git rev-parse --show-toplevel)

            # Symlink private-build-plans.toml into the submodule
            ln -sf "$ROOT/private-build-plans.toml" \
                   "$ROOT/lib/iosevka/private-build-plans.toml"

            # Create dist/ at repo root if it doesn't exist
            mkdir -p "$ROOT/dist"

            # Symlink dist/ from inside the submodule to repo root
            ln -sf "$ROOT/dist" \
                   "$ROOT/lib/iosevka/dist"

            echo "✓ Symlinks set up. Run: cd lib/iosevka && npm install && npm run build -- ttf::YourPlan"
          '';
        };

        # Optional: a Nix package that runs the full build reproducibly
        packages.default = pkgs.stdenv.mkDerivation {
          name = "lib/iosevka-custom";
          src = ./.;

          nativeBuildInputs = with pkgs; [
            nodejs_20
            ttfautohint
            nodePackages.npm
          ];

          buildPhase = ''
            # Copy submodule source (can't use symlinks in sandbox)
            cp -r lib/iosevka build-dir
            cp private-build-plans.toml build-dir/private-build-plans.toml

            cd build-dir
            npm ci
            npm run build -- ttf::fd-conduit-term
          '';

          installPhase = ''
            mkdir -p $out/fonts
            cp -r dist/*/ttf/*.ttf $out/fonts/
          '';
        };
      });
}

