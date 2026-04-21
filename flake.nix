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
        build-fonts = pkgs.writeShellScriptBin "build-fonts" ''
          set -e
          ROOT=$(git rev-parse --show-toplevel)

          cd "$ROOT/lib/iosevka"
          npm ci
          npm run build -- ttf-unhinted::fd-conduit-term ttf-unhinted::fd-conduit-term-nf

          cd "$ROOT"
          src="$ROOT/dist/fd-conduit-term-nf/TTF-Unhinted"
          out="$ROOT/dist/fd-conduit-term-nf"
          for font in "$src"/*.ttf; do
            nerd-font-patcher --mono --complete --makegroups -1 \
              --outputdir "$out" "$font"
          done
          rm -rf "$src"
        '';
      in {
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            nodejs_20
            ttfautohint
            nerd-font-patcher
            build-fonts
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
            ln -sf "$ROOT/dist" "$ROOT/lib/iosevka"

            patch_fonts() {
              local src="$ROOT/dist/fd-conduit-term-nf/TTF-Unhinted"
              local out="$ROOT/dist/fd-conduit-term-nf"
              mkdir -p "$out"
              for font in "$src"/*.ttf; do
                nerd-font-patcher --mono --complete --makegroups -1 \
                  --outputdir "$out" "$font"
              done
              rm -rf "$src"
            }

            echo "✓ Symlinks set up. Run: build-fonts"
          '';
        };

        # Optional: a Nix package that runs the full build reproducibly
        packages.default = pkgs.stdenv.mkDerivation {
          name = "lib/iosevka-custom";
          src = ./.;

          nativeBuildInputs = with pkgs; [
            nodejs_20
            ttfautohint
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

