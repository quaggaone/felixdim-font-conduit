# fd-conduit

A custom [Iosevka](https://typeof.net/Iosevka/) build: a `term`-spacing,
`sans`-serif monospace font based on the IBM Plex Mono style (`ss15`), with a
slashed zero and a Sulzbacher eszet.

Two variants are produced:

| Variant | Description |
| --- | --- |
| `fd-conduit-term` | The base font. |
| `fd-conduit-term-nf` | The base font patched with [Nerd Fonts](https://www.nerdfonts.com/) glyphs. |

The font design lives in [`private-build-plans.toml`](./private-build-plans.toml),
which is the single source of truth for the build.

## Requirements

- [Nix](https://nixos.org/download) with flakes enabled.

That's it — Iosevka and its toolchain (Node, `ttfautohint`, the Nerd Fonts
patcher) come from nixpkgs, so nothing else needs to be installed.

## Building the fonts

Build both variants and copy the resulting `.ttf` files into `dist/`:

```sh
nix run .#sync-dist
```

This builds everything (no separate `nix build` needed) and writes to:

```
dist/fd-conduit-term/TTF-Unhinted/*.ttf
dist/fd-conduit-term-nf/*.ttf
```

> [!WARNING]
> **This takes a while and will fully load your machine.** The first run compiles
> Iosevka from source and then runs the Nerd Fonts patcher — expect **at least
> ~15 minutes**. Iosevka's build is intentionally parallel and, as its author
> notes, **_will_ saturate your CPU and memory** for the duration. Don't be
> alarmed by fans spinning up and the system feeling loaded — that's expected.
>
> Later runs are near-instant unless you change `private-build-plans.toml` or
> update nixpkgs.

Then commit the fonts:

```sh
git add dist/
git commit
```

### Building without copying to `dist/`

To build and inspect the output without touching `dist/`:

```sh
nix build .#fd-conduit-term-nf   # or .#fd-conduit-term
ls result/share/fonts/truetype/
```

The output lands in the read-only Nix store, symlinked as `./result`.

## Changing the design

Edit [`private-build-plans.toml`](./private-build-plans.toml) — the Nix build
reads the plan directly from it, so there's no duplicated configuration to keep
in sync. After editing, re-run `nix run .#sync-dist`.

## Updating Iosevka

The Iosevka version is whatever the pinned nixpkgs provides. To move to a newer
release:

```sh
nix flake update
```

## Development shell

`nix develop` drops you into a shell with `nodejs`, `ttfautohint`, and
`nerd-font-patcher` on `PATH` for ad-hoc work.
