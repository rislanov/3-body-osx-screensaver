# ThreeBody 0.3.1

Three stars now trace each choreography for one complete period before the next orbit fades in. The stars move at the same speed as in 0.3.0. At the default 2× speed the median scene lasts about three minutes.

- Only the selected orbit is decoded into memory. The 150 paths, saved rounds, palettes and live simulations are unchanged.
- An active preview can resume after a window change. An explicit stop still cancels the restart.
- Trail rendering reuses vertices shared by adjacent segments.
- The smaller ZIP includes the preview, saver, license, orbit credits and installation instructions. Browse the [Cinematic](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.3.1/docs/gallery.md) and [Gravity Fabric](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.3.1/docs/gallery-fabric.md) galleries online.
- Read [Why the screensaver went black](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.3.1/docs/ENGINEERING.md) for the history of an earlier rendering bug.

**Known issue on macOS 27.2.1.** The System Settings thumbnail went black after both fullscreen exits tested on build 21. Quit and reopen System Settings to restore motion. The standalone window reattachment test passes, but the installed preview regression remains open.

## Installation

Build 21 targets Apple Silicon and macOS 14 or later. Stop the saver before updating. If macOS still shows the old version, log out and back in to reload the module.

- **ZIP** — Open ThreeBodyPreview.app to try it. Open ThreeBody.saver for the system installation dialog.
- **PKG** — The installer requires administrator authorization. It installs ThreeBodyPreview.app in `/Applications` and ThreeBody.saver in `/Library/Screen Savers`.

Select ThreeBody in System Settings → Screen Saver. In the preview, press **N** for the next orbit or **R** to redraw. To uninstall, select a different saver and remove only the installed ThreeBody.saver and ThreeBodyPreview.app bundles.

The installer is unsigned and the bundles have ad hoc signatures. This release is not notarized and downloaded builds may be blocked by Gatekeeper. Do not disable system protections. See the [build instructions](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.3.1/README.md#build-and-run) to build locally.

The precomputed paths come from [Milovan Šuvakov’s Three-Body Catalogue](https://suvakov.github.io/three-body-catalogue/). We integrated, rotated and resampled the data under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See [Scientific Background & Credits](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.3.1/README.md#scientific-background--credits) for the paper and sources.
