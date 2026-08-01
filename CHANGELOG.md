# Changelog

All notable changes to this project are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/).

## [0.1.0] - 2026-08-01

### added

- slashed zero and sulzbacher eszet to the build plan
- readme with build and usage instructions
- changelog

### changed

- build the fonts reproducibly via the nixpkgs iosevka package instead of an
  impure submodule build; it now runs in the pure sandbox with no network access
- regenerate the fonts in `dist/` (iosevka 34.7.0)

### removed

- the `lib/iosevka` git submodule

## [0.0.1] - 2026-04-21

### added

- initial fd-conduit-term and fd-conduit-term-nf fonts
