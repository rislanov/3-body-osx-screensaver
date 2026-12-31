# ThreeBody 0.4.1 · Signed and notarized for macOS

[English](https://github.com/rislanov/3-body-osx-screensaver/blob/main/docs/RELEASE-NOTES.md) · [Русский](https://github.com/rislanov/3-body-osx-screensaver/blob/main/docs/RELEASE-NOTES_RU.md) · [Српски](https://github.com/rislanov/3-body-osx-screensaver/blob/main/docs/RELEASE-NOTES_SR.md)

This is the first ThreeBody release signed with Developer ID and notarized by Apple. The installer includes a notarization ticket for the package. In the ZIP, the preview app and screen saver each include their own ticket. The scenes, controls and saved settings are unchanged from 0.4.0.

[Try New Year in your browser](https://rislanov.github.io/3-body-osx-screensaver/#new-year) or install ThreeBody to see the tree on your Mac.

![Three gold stars moving along the branches of a glowing evergreen](https://raw.githubusercontent.com/rislanov/3-body-osx-screensaver/v0.4.1/docs/media/new-year.gif)

*The first 12 seconds at the default 2× speed, captured from the Metal renderer.*

## Turn on New Year

- **Screen saver** — Select ThreeBody in System Settings → Screen Saver. Open **Options** and choose **Scenes → New Year**.
- **Preview** — Open ThreeBodyPreview.app, press **⌘,** and choose **Scenes → New Year**. Press **R** to return the stars to their opening positions.

The preview and screen saver save their settings separately. You can adjust Speed, Glow and Quality. The tree repeats continuously until you choose another scene. Upgrading preserves your settings and the 150-orbit shuffle.

## Installation

Build 26 targets Apple Silicon and macOS 14 or later. Stop the saver before updating. If macOS still shows the old version, log out and back in to reload the module.

- **ZIP** — Open ThreeBodyPreview.app to try it. Open ThreeBody.saver for the system installation dialog.
- **PKG** — The installer requires administrator authorization. It installs ThreeBodyPreview.app in `/Applications` and ThreeBody.saver in `/Library/Screen Savers`.

To uninstall, select a different saver and remove only the installed ThreeBody.saver and ThreeBodyPreview.app bundles.

For the signed downloads, use the [GitHub release assets](https://github.com/rislanov/3-body-osx-screensaver/releases/tag/v0.4.1). Local builds and development artifacts use ad hoc signatures.

The precomputed paths come from [Milovan Šuvakov’s Three-Body Catalogue](https://suvakov.github.io/three-body-catalogue/). We integrated, rotated and resampled the data under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See [Scientific Background & Credits](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.4.1/README.md#scientific-background--credits) for the paper and sources.
