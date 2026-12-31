# ThreeBody 0.4.0 · New Year

Three gold stars light up a tree. One starts at the top and two on the lower branches. Each follows its own path in [orbit 21.542p1-D1-36-1](https://suvakov.github.io/three-body-catalogue/#21.542p1-D1-36-1). The green outline stays lit as the stars move.

![Three gold stars moving along the branches of a glowing evergreen](https://raw.githubusercontent.com/rislanov/3-body-osx-screensaver/v0.4.0/docs/media/new-year.gif)

*The first 12 seconds at the default 2× speed, captured from the Metal renderer.*

## Turn on New Year

- **Screen saver** — Select ThreeBody in System Settings → Screen Saver. Open **Options** and choose **Scenes → New Year**.
- **Preview** — Open ThreeBodyPreview.app, press **⌘,** and choose **Scenes → New Year**. Press **R** to return the stars to their opening positions.

The preview and screen saver save their settings separately. You can adjust Speed, Glow and Quality. The tree repeats continuously until you choose another scene. Upgrading preserves your settings and the 150-orbit shuffle.

## Installation

Build 25 targets Apple Silicon and macOS 14 or later. Stop the saver before updating. If macOS still shows the old version, log out and back in to reload the module.

- **ZIP** — Open ThreeBodyPreview.app to try it. Open ThreeBody.saver for the system installation dialog.
- **PKG** — The installer requires administrator authorization. It installs ThreeBodyPreview.app in `/Applications` and ThreeBody.saver in `/Library/Screen Savers`.

To uninstall, select a different saver and remove only the installed ThreeBody.saver and ThreeBodyPreview.app bundles.

The installer is unsigned and the bundles have ad hoc signatures. This release is not notarized and downloaded builds may be blocked by Gatekeeper. Do not disable system protections. See the [build instructions](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.4.0/README.md#build-and-run) to build locally.

The precomputed paths come from [Milovan Šuvakov’s Three-Body Catalogue](https://suvakov.github.io/three-body-catalogue/). We integrated, rotated and resampled the data under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See [Scientific Background & Credits](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.4.0/README.md#scientific-background--credits) for the paper and sources.
