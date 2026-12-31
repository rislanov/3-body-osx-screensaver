# ThreeBody

[English](README.md) · [Русский](README_RU.md) · [Српски](README_SR.md) · [Contributing](CONTRIBUTING.md)

[![CI on main](https://img.shields.io/github/actions/workflow/status/rislanov/3-body-osx-screensaver/ci.yml?branch=main&label=CI&logo=github)](https://github.com/rislanov/3-body-osx-screensaver/actions/workflows/ci.yml?query=branch%3Amain)
[![Latest release](https://img.shields.io/github/v/release/rislanov/3-body-osx-screensaver?color=ea7c32)](https://github.com/rislanov/3-body-osx-screensaver/releases/latest)
[![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-f05138?logo=swift&logoColor=f97348)](Package.swift)
[![macOS 14+ on Apple Silicon](https://img.shields.io/badge/macOS-14%2B%20%C2%B7%20Apple%20Silicon-6264ce?logo=apple)](#install)
[![Apache 2.0 license](https://img.shields.io/badge/license-Apache%202.0-147cb3)](LICENSE)

[![Download the latest ThreeBody installer for macOS (.pkg)](https://img.shields.io/badge/Download_for_macOS-.pkg-198754?style=for-the-badge&logo=apple&logoColor=white)](https://rislanov.github.io/3-body-osx-screensaver/download.html)
[![Play the interactive demo](https://img.shields.io/badge/Play_interactive_demo-4657b6?style=for-the-badge)](https://rislanov.github.io/3-body-osx-screensaver/)

ThreeBody is a native **macOS screen saver**. Three stars chase each other along a single orbit, drawing a dragonfly, a chrysanthemum and 148 other shapes. Swift and Metal render everything offline.

[![Three stars trace the wings and tail of Dragonfly in Cinematic mode](docs/media/dragonfly.gif)](https://rislanov.github.io/3-body-osx-screensaver/#dragonfly)

*Dragonfly · Cinematic · accelerated playback. [Try eight orbits and the New Year tree in your browser](https://rislanov.github.io/3-body-osx-screensaver/).*

## Install

**Apple Silicon · macOS 14 or later**

1. [Download the latest installer](https://rislanov.github.io/3-body-osx-screensaver/download.html). Stop the screen saver first if you’re upgrading.
2. Open the `.pkg` and approve the installation. It installs ThreeBodyPreview in Applications and ThreeBody in `/Library/Screen Savers`.

**Using 0.4.1?** Check the version in the downloaded filename. In 0.4.1, open ThreeBodyPreview from Applications, click **Open Screen Saver Settings**, select ThreeBody and use **Options** in macOS. **Settings** in the app only changes the preview. If Options won’t open, close the screen saver panel, quit System Settings (⌘Q) and reopen it.

### Set up ThreeBody 0.5.1

The installer leaves your current screen saver selected. If you already use ThreeBody, skip step 2 below.

1. Open **ThreeBodyPreview** from the last page of Installer or from Applications.
2. Click **Choose Screen Saver in macOS**. Select **Custom** if shown. Scroll down to **Other → Show All**, scroll down again and select **ThreeBody**. Choose how long your Mac should wait before starting the screen saver and click **Done**.
3. Back in ThreeBodyPreview, click **Customize Animation** (⌘,), choose a scene and click **Apply to Screen Saver**.

**Optional check.** Click **Check in macOS**, make sure ThreeBody is selected and click the picture at the top to play it full screen, even if the picture is black.

**Still seeing the old scene?** Exit full screen and click the picture again. If needed, close the panel, quit System Settings (⌘Q) and reopen it. If the problem persists after an upgrade, save your work, log out of macOS and log back in.

**[ZIP](https://github.com/rislanov/3-body-osx-screensaver/releases/latest)** — Open **ThreeBodyPreview.app** in the extracted folder to try the animation. To use it as a screen saver, open **ThreeBody.saver** to install it, then select ThreeBody in macOS.

Starting with 0.4.1, official releases use Developer ID signing and Apple notarization. The installer carries a ticket for the package. In the ZIP, the preview app and screen saver each carry their own ticket.

[Upgrading from a per-user installation](docs/RELEASING.md#moving-from-a-per-user-installation) · [Verify or remove a download](docs/RELEASING.md#artifacts-and-installation)

## One orbit, two views

Chrysanthemum at the same instant in both modes. Select a gallery to explore all 150 orbits.

| [Cinematic](docs/gallery.md) | [Gravity Fabric](docs/gallery-fabric.md) |
| :---: | :---: |
| [![Three stars tracing ten petals against a dark sky](docs/media/orbits/cinematic/chrysanthemum.webp)](docs/gallery.md) | [![The same ten petals above a grid bending around each star](docs/media/orbits/fabric/chrysanthemum.webp)](docs/gallery-fabric.md) |

## Choreography

The screen saver starts in **Cinematic** at **2×**. Under **Scenes → Choreography**, three stars share a closed path, each one third of a period behind the next. Their trails fade, leaving a fine outline. After a full period, the next orbit appears. Each shuffle plays all 150 once.

These orbits use precomputed paths. Choose **Auto**, **Chaotic** or **Figure Eight** for live Newtonian simulation.

## New Year

[![Three gold stars light up the branches of a glowing evergreen](docs/media/new-year.png)](https://rislanov.github.io/3-body-osx-screensaver/#new-year)

Choose **Scenes → New Year** or [play it in your browser](https://rislanov.github.io/3-body-osx-screensaver/#new-year). Each star follows a different path in [orbit 21.542p1-D1-36-1](https://suvakov.github.io/three-body-catalogue/#21.542p1-D1-36-1). The branches stay lit as the scene loops independently of the shuffle.

## Controls and settings

**Apply to Screen Saver** saves your animation for the next time ThreeBody starts. You can quit ThreeBodyPreview. If you close **Customize Animation** or quit with new edits, choose **Apply to Screen Saver**, **Keep in Preview** to save only in the app, or **Cancel** to continue editing.

To use a draft later, reopen **Customize Animation** and click **Apply to Screen Saver**.

You can also use **Options** in System Settings. Those edits take precedence until you apply again from ThreeBodyPreview. If Options won’t open, use ThreeBodyPreview or close the Screen Saver panel and quit System Settings (⌘Q) before reopening it. JSON import and export are still available for replaying a scene.

| Preview key | Action |
| --- | --- |
| Space | Pause or resume |
| N / R | Next scene / restart |
| F / H | Toggle fullscreen / hide controls |
| D | Toggle diagnostics |

## Engineering

Metal captured three moving stars while macOS displayed a black screen. [How we tracked down the blank screen](docs/ENGINEERING.md) follows the investigation from the first missing frame to a second screen saver running behind the first.

## Build and run

On an Apple Silicon Mac with Xcode, Swift 5.9 or later and Python 3, run these commands from the repository root.

```sh
./script/build_and_run.sh
swift test -c release
```

[Development guide](docs/DEVELOPMENT.md) · [Packaging and signing](docs/RELEASING.md) · [Changelog](CHANGELOG.md) · [Validation results](docs/validation/README.md) · [Open hardware checks](docs/ACCEPTANCE.md)

## Scientific Background & Credits

Thank you to **Milovan Šuvakov** for making the [Three-Body Catalogue](https://suvakov.github.io/three-body-catalogue/) and its [data and tools on GitHub](https://github.com/suvakov/three-body-catalogue) publicly available. His paper, [*A catalogue of over a million periodic orbits of the planar three-body problem*](https://arxiv.org/abs/2612.44942), describes the research behind the catalogue.

- **Orbit data** © 2026 Milovan Šuvakov, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). We selected 150 sets of initial conditions, integrated the trajectories, rotated the curves and resampled them for offline playback. [Orbit credits](Resources/Orbits.txt) match each display name to its catalogue ID and list earlier publications where applicable.
- **New Year** uses a separate [catalogue entry](script/new_year.csv). The build includes all three tracks and their light masks.
- **Numerical solver** adapted from Šuvakov’s `data/check_orbit.py` under the [MIT License](https://opensource.org/license/mit). The offline generator `script/make_orbits.py` retains the original copyright and license notice.

## License

ThreeBody’s original code is licensed under [Apache 2.0](LICENSE). The orbit data and adapted numerical solver have the separate licenses listed above.
