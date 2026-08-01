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

        # Reproducible custom Iosevka via nixpkgs. buildNpmPackage pins the npm
        # deps (npmDepsHash), so this builds inside the pure sandbox — no
        # `npm ci` network access and no Iosevka submodule required.
        #
        # private-build-plans.toml is passed through verbatim (single source of
        # truth). We build BOTH plans in one invocation, mirroring the original
        # `npm run build -- ttf-unhinted::fd-conduit-term ttf-unhinted::fd-conduit-term-nf`.
        # Building the real plan keys keeps Iosevka's filenames as authored:
        # each plan's `family` drives its names (fd-conduit-term-*, and the
        # separate fd-conduit-term-nf plan → fd-conduit-term-nf-*).
        # `set` only satisfies a nixpkgs assertion and labels the store path.
        iosevka-unhinted =
          (pkgs.iosevka.override {
            set = "-fd-conduit";
            privateBuildPlan = builtins.readFile ./private-build-plans.toml;
          }).overrideAttrs (_: {
            buildPhase = ''
              export HOME=$TMPDIR
              runHook preBuild
              npm run build --no-update-notifier -- \
                ttf-unhinted::fd-conduit-term ttf-unhinted::fd-conduit-term-nf \
                --jCmd=$NIX_BUILD_CORES --verbosity=9 | cat
              runHook postBuild
            '';
            # Keep each plan's unhinted TTFs in its own subdir of $out.
            installPhase = ''
              runHook preInstall
              for plan in fd-conduit-term fd-conduit-term-nf; do
                install -d "$out/$plan"
                install "dist/$plan/TTF-Unhinted"/* "$out/$plan"
              done
              runHook postInstall
            '';
          });

        # Base font: the plain unhinted fd-conduit-term TTFs.
        fd-conduit-term = pkgs.stdenvNoCC.mkDerivation {
          name = "fd-conduit-term";
          dontUnpack = true;
          installPhase = ''
            runHook preInstall
            install -d "$out/share/fonts/truetype"
            install ${iosevka-unhinted}/fd-conduit-term/* "$out/share/fonts/truetype"
            runHook postInstall
          '';
        };

        # Nerd Font-patched variant: patch the dedicated fd-conduit-term-nf plan
        # (whose family is "fd-conduit-term-nf"), so patched files keep -nf.
        fd-conduit-term-nf = pkgs.stdenvNoCC.mkDerivation {
          name = "fd-conduit-term-nf";
          dontUnpack = true;
          nativeBuildInputs = [ pkgs.nerd-font-patcher ];

          buildPhase = ''
            runHook preBuild
            export HOME=$TMPDIR
            mkdir -p out
            for font in ${iosevka-unhinted}/fd-conduit-term-nf/*.ttf; do
              nerd-font-patcher --mono --complete --makegroups -1 \
                --outputdir out "$font"
            done
            runHook postBuild
          '';

          installPhase = ''
            runHook preInstall
            install -d "$out/share/fonts/truetype"
            install out/*.ttf "$out/share/fonts/truetype"
            runHook postInstall
          '';
        };

        # Builds the fonts and copies them into ./dist/<name>/ in the working
        # tree so they can be committed. Run with `nix run .#sync-dist`.
        sync-dist = pkgs.writeShellApplication {
          name = "sync-dist";
          runtimeInputs = [ pkgs.git ];
          text = ''
            root=$(git rev-parse --show-toplevel)
            # Preserve the original dist/ layout: the base font lives under a
            # TTF-Unhinted/ subdir, the Nerd Font-patched variant sits flat.
            for pair in \
              "fd-conduit-term/TTF-Unhinted:${fd-conduit-term}" \
              "fd-conduit-term-nf:${fd-conduit-term-nf}"; do
              subpath=''${pair%%:*}
              store=''${pair#*:}
              top=''${subpath%%/*}
              dest="$root/dist/$subpath"
              rm -rf "$root/dist/$top"
              mkdir -p "$dest"
              cp "$store"/share/fonts/truetype/*.ttf "$dest"/
              chmod 644 "$dest"/*.ttf
            done
            echo "✓ Synced fonts into dist/"
          '';
        };
      in {
        packages = {
          inherit fd-conduit-term fd-conduit-term-nf sync-dist;
          default = fd-conduit-term-nf;
        };

        apps.sync-dist = {
          type = "app";
          program = "${sync-dist}/bin/sync-dist";
        };

        # Tooling for hacking on the font (edit private-build-plans.toml, then
        # `nix build .#fd-conduit-term-nf`). No submodule symlinking needed.
        devShells.default = pkgs.mkShell {
          packages = [
            pkgs.nodejs_20
            pkgs.ttfautohint
            pkgs.nerd-font-patcher
          ];
        };
      });
}
