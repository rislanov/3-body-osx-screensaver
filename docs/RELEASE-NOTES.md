ThreeBody 0.3.0 adds 100 new orbits to Choreography.

- Explore all 150 orbits in the [Cinematic](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.3.0/docs/gallery.md) and [Gravity Fabric](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.3.0/docs/gallery-fabric.md) galleries. Try Blue Morpho, Marigold and Cosmos.
- Each orbit plays for two periods. Random rounds show every orbit once before reshuffling. Upgrading from 0.2.0 adds the new orbits to your unfinished round.
- A fixed seed repeats the sequence within this version. The order can differ from 0.2.0. Auto, Chaotic and Figure Eight keep their original live simulations.
- The precomputed paths come from [Milovan Šuvakov’s Three-Body Catalogue](https://suvakov.github.io/three-body-catalogue/). We integrated, rotated and resampled the data under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See [Scientific Background & Credits](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.3.0/README.md#scientific-background--credits) for the paper and sources.
- The default is now **Cinematic + Choreography at 2×**. This applies on first launch, on Reset and when upgrading without saved settings. Your saved preferences stay in place.
- Softer colored trails make the growing outline easier to see.
- Build 19 targets Apple Silicon and macOS 14 or later.

**Upgrading from 0.2.0?** Stop the screen saver before installing. If macOS still shows the old version, log out and back in to reload the module.

The PKG installs the preview to `/Applications` and the saver to `/Library/Screen Savers` with administrator authorization. Screen saver selection remains manual. ZIP and SHA-256 checksums are also provided.

The installer is unsigned and the bundles have ad hoc signatures. This release is not notarized and downloaded builds may be blocked by Gatekeeper. Do not disable system protections. See the repository's development instructions to build locally.
