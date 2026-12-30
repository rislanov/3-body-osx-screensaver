ThreeBody 0.2.0 adds Choreography.

- Choose Scenes → Choreography for 50 orbits including Dragonfly in Gravity Fabric or Cinematic.
- Each orbit plays for two periods. Random rounds show every orbit once before reshuffling.
- Use a fixed seed to replay the sequence. Auto, Chaotic and Figure Eight keep their original live simulations.
- The precomputed paths come from [Milovan Šuvakov’s Three-Body Catalogue](https://suvakov.github.io/three-body-catalogue/). We integrated, rotated and resampled the data under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See [Scientific Background & Credits](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.2.0/README.md#scientific-background--credits) for the paper and sources.
- Start in Cinematic with Choreography on first launch. Saved preferences are preserved. Five palettes, softly lit close passes and a slow zoom bring out the evolving curves.
- Build 17 targets Apple Silicon and macOS 14 or later.

The PKG installs the preview to `/Applications` and the saver to `/Library/Screen Savers` with administrator authorization. Screen saver selection remains manual. ZIP and SHA-256 checksums are also provided.

The installer is unsigned; contained bundles are ad-hoc signed. This release is not notarized and downloaded builds may be blocked by Gatekeeper. Do not disable system protections. See the repository's development instructions to build locally.
