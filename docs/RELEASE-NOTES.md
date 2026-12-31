# ThreeBody 0.5.3 · Screen saver settings and multiple displays

[English](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.5.3/docs/RELEASE-NOTES.md) · [Русский](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.5.3/docs/RELEASE-NOTES_RU.md) · [Српски](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.5.3/docs/RELEASE-NOTES_SR.md)

- ThreeBodyPreview now picks up changes made in **Options** in System Settings. **Load Saver** lets you replace a separate draft with the last known screen saver settings. Preview asks before applying over newer changes.
- All quality modes are capped at 30 FPS per display. **Auto** reduces rendering resolution on multiple large displays. **High** keeps full resolution, and **Low** further limits GPU work.

Update both ThreeBodyPreview and ThreeBody.saver. Open **Options** once after upgrading, then return to ThreeBodyPreview. If you kept a draft, choose **Customize Animation → Load Saver** to load the saver settings. If they look stale after signing in again, reopen Options.

[Try New Year in your browser](https://rislanov.github.io/3-body-osx-screensaver/#new-year) or install ThreeBody to see the tree on your Mac.

![Three gold stars moving along the branches of a glowing evergreen](https://raw.githubusercontent.com/rislanov/3-body-osx-screensaver/v0.5.3/docs/media/new-year.gif)

*The first 12 seconds at the default 2× speed, captured from the Metal renderer.*

## Turn on New Year

- **PKG** — Open **ThreeBodyPreview** from the last page of Installer or from Applications.
- **ZIP** — Open **ThreeBodyPreview.app** in the extracted folder to try the animation. To use it as a screen saver, open **ThreeBody.saver** to install it, then select ThreeBody in macOS.

The installer leaves your current screen saver selected. If you already use ThreeBody, skip step 1 below.

1. Click **Choose Screen Saver in macOS**. Select **Custom** if shown. Scroll down to **Other → Show All**, scroll down again and select **ThreeBody**. Choose how long your Mac should wait before starting the screen saver and click **Done**.
2. In **ThreeBodyPreview → Customize Animation** (⌘,), choose **Scenes → New Year**. Adjust Speed, Glow and Quality, then click **Apply to Screen Saver**.

**Optional check.** Click **Check in macOS**, make sure ThreeBody is selected and click the picture at the top to play it full screen, even if the picture is black.

**Still seeing the old scene?** Exit full screen and quit System Settings (⌘Q). In ThreeBodyPreview, click **Apply to Screen Saver**, then **Check in macOS**. If the old scene persists, [check for an older copy of ThreeBody](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.5.3/docs/RELEASING.md#moving-from-a-per-user-installation).

**Apply to Screen Saver** saves your animation. If ThreeBody 0.5.3 is already running, allow a few seconds for the change to appear. You can quit ThreeBodyPreview. If you close **Customize Animation** or quit with new edits, choose **Apply to Screen Saver**, **Keep in Preview** to save only in the app, or **Cancel** to continue editing.

To use a draft later, reopen **Customize Animation** and click **Apply to Screen Saver**.

## Installation

Build 30 targets Apple Silicon and macOS 14 or later. Before upgrading, stop the screen saver and quit System Settings (⌘Q). The PKG requires administrator approval and installs the app in Applications and the saver in `/Library/Screen Savers`.

[Upgrading from a per-user installation](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.5.3/docs/RELEASING.md#moving-from-a-per-user-installation)

To uninstall, select a different saver and remove only the installed ThreeBody.saver and ThreeBodyPreview.app bundles.

For the signed downloads, use the [GitHub release assets](https://github.com/rislanov/3-body-osx-screensaver/releases/tag/v0.5.3). Local builds and development artifacts use ad hoc signatures.

The precomputed paths come from [Milovan Šuvakov’s Three-Body Catalogue](https://suvakov.github.io/three-body-catalogue/). We integrated, rotated and resampled the data under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See [Scientific Background & Credits](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.5.3/README.md#scientific-background--credits) for the paper and sources.
