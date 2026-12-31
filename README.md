# ThreeBody

[![CI on main](https://img.shields.io/github/actions/workflow/status/rislanov/3-body-osx-screensaver/ci.yml?branch=main&label=CI&logo=github)](https://github.com/rislanov/3-body-osx-screensaver/actions/workflows/ci.yml?query=branch%3Amain)
[![Latest release](https://img.shields.io/github/v/release/rislanov/3-body-osx-screensaver?color=ea7c32)](https://github.com/rislanov/3-body-osx-screensaver/releases/latest)
[![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-f05138?logo=swift&logoColor=f97348)](Package.swift)
[![macOS 14+ on Apple Silicon](https://img.shields.io/badge/macOS-14%2B%20%C2%B7%20Apple%20Silicon-6264ce?logo=apple)](#install)
[![Apache 2.0 license](https://img.shields.io/badge/license-Apache%202.0-147cb3)](LICENSE)

[![Download the latest ThreeBody installer for macOS (.pkg)](https://img.shields.io/badge/Download_for_macOS-.pkg-198754?style=for-the-badge&logo=apple&logoColor=white)](https://rislanov.github.io/3-body-osx-screensaver/download.html)
[![Play the interactive demo](https://img.shields.io/badge/Play_interactive_demo-4657b6?style=for-the-badge)](https://rislanov.github.io/3-body-osx-screensaver/)

Three stars follow a single path. Together they draw the wings of a dragonfly, the petals of a chrysanthemum and 148 other shapes.

ThreeBody is a native macOS screensaver built with Swift and Metal. It starts with **150 precomputed three-body choreographies**. Switch to Auto, Chaotic or Figure Eight for live Newtonian simulation. Everything runs offline, with no account, audio or background service.

[![Three stars trace the butterfly-shaped wings of Dragonfly in Cinematic mode](docs/media/dragonfly.gif)](https://rislanov.github.io/3-body-osx-screensaver/#dragonfly)

*Dragonfly · Cinematic · accelerated playback*

## One orbit, two views

Chrysanthemum at the same instant in both modes. Select a gallery to explore all 150 orbits.

| [Cinematic](docs/gallery.md) | [Gravity Fabric](docs/gallery-fabric.md) |
| :---: | :---: |
| [![Three stars tracing ten petals against a dark sky](docs/media/orbits/cinematic/chrysanthemum.webp)](docs/gallery.md) | [![The same ten petals above a grid bending around each star](docs/media/orbits/fabric/chrysanthemum.webp)](docs/gallery-fabric.md) |

## New Year

One gold star starts at the top of the tree and two start on the lower branches. Each follows its own path in [orbit 21.542p1-D1-36-1](https://suvakov.github.io/three-body-catalogue/#21.542p1-D1-36-1). The green branches stay lit as the stars move.

**[Play New Year in your browser →](https://rislanov.github.io/3-body-osx-screensaver/#new-year)**

[![Three gold stars moving along the glowing green branches of a Christmas tree against a starry sky](docs/media/new-year.gif)](https://rislanov.github.io/3-body-osx-screensaver/#new-year)

*The first 12 seconds at the default 2× speed, captured directly from ThreeBody’s Metal renderer.*

Select **Scenes → New Year** in ThreeBody’s settings. The scene repeats continuously, separate from the 150-orbit shuffle. Adjust **Speed**, **Glow** and **Quality** as usual. Press **R** in the preview to bring the stars back to the tips of the tree.

To try New Year after installing the PKG without changing your saved settings, run `open -n /Applications/ThreeBodyPreview.app --args --preset new-year`.

## Why the screensaver went black

Metal captured all three stars while the fullscreen saver showed a black screen. Fixing presentation got the first launch working. On the next launch, macOS could restart an old view alongside a new one. [Follow the investigation](docs/ENGINEERING.md) from drawable IDs to duplicate renderers and the memory left behind after exit.

## Install

**ThreeBody 0.4.1** (build 26) requires Apple Silicon and macOS 14 or later.

On macOS 27.2.1, the preview resumed after fullscreen in [installed checks on builds 23 and 24](docs/validation/0.3.1.md#recovery-on-build-23). If the preview goes black on builds 20 or 21, quit and reopen System Settings.

Download the `.pkg` or ZIP from the [latest GitHub release](https://github.com/rislanov/3-body-osx-screensaver/releases/latest). The installer requires administrator authorization and installs the following bundles.

- `/Applications/ThreeBodyPreview.app`
- `/Library/Screen Savers/ThreeBody.saver`

Select ThreeBody in System Settings → Screen Saver after installation. The installer does not select the saver, change lock settings, or terminate the system host. Stop the saver before updating. macOS may keep an old module loaded until logout/login. If you previously installed a per-user copy, do not move or remove it while macOS still has it loaded. See the [migration instructions](docs/RELEASING.md#moving-from-a-per-user-installation) before switching to the system-wide package.

Starting with 0.4.1, official downloads use **Developer ID signing and Apple notarization**. The installer, preview app and screen saver each carry a notarization ticket. Earlier releases, local builds and development artifacts use ad hoc signatures and an unsigned installer. See [Releasing](docs/RELEASING.md) for verification instructions.

The ZIP contains the same bundles plus documentation for manual installation. Open `ThreeBody.saver` to use the system installation dialog, or run the preview app directly.

To uninstall, select another saver and remove only the installed `ThreeBody.saver` and `ThreeBodyPreview.app`. Leave the parent folders intact.

## Build and run

Requires Apple Silicon, Xcode with a macOS SDK, Swift 5.9 or later, and Python 3 for build metadata. No third-party package dependencies; Python is not a runtime dependency.

```sh
./script/build_and_run.sh       # build both bundles and launch preview
swift test -c release           # physics and scene tests
./script/build.sh               # build bundles in dist/
./script/package.sh             # build PKG, ZIP, and SHA-256 checksums
./script/verify-package.sh      # inspect package without installing it
./script/verify.sh              # local GUI lifecycle and image checks
```

Outputs: `dist/ThreeBodyPreview.app`, `dist/ThreeBody.saver`, and `dist/ThreeBody-0.4.1-macos-arm64.{pkg,zip,sha256}`. To package an existing build, use `./script/package.sh --no-build`; stale versions and diagnostic builds are rejected.

The Codex Run action invokes `script/build_and_run.sh`. If Xcode's optional Metal compiler is missing, the build bundles shader source for local runtime compilation. With the compiler installed, the build also includes a compiled metallib.

## Choreography

The first launch and **Reset** select **Cinematic** and **Scenes → Choreography** at **2×**. Existing preferences are preserved. Each orbit uses one of five palettes. When two stars pass close together, their halos brighten. Three stars draw one of 150 handpicked paths, from the wings of Blue Morpho to the ten petals of Chrysanthemum. A faint line remains as their colored trails fade. After one full period the scene fades to the next orbit. In the preview, press **N** to move on or **R** to redraw the current orbit.

Each random round shows all 150 once. Upgrading from 0.2.0 adds the 100 new paths to the unfinished round. The next round starts with a different orbit from the last one shown. With **Randomize each start** enabled, the preview app and full screen saver remember their progress separately across launches. System Settings previews have a temporary queue. Turn randomization off for a repeatable sequence. JSON exports include the current orbit, its phase seed and the remaining choices.

## Scientific Background & Credits

In a three-body choreography, three equal masses follow the same closed path, each a third of a period behind the next. Together they trace the entire curve in one third of a period. ThreeBody plays these paths from precomputed samples. Auto, Chaotic and Figure Eight use live Newtonian simulations.

Thank you to **Milovan Šuvakov** for making the [Three-Body Catalogue](https://suvakov.github.io/three-body-catalogue/) and its [data and tools on GitHub](https://github.com/suvakov/three-body-catalogue) publicly available. His paper, [*A catalogue of over a million periodic orbits of the planar three-body problem*](https://arxiv.org/abs/2612.44942), describes the research behind the catalogue.

- **Orbit data** © 2026 Milovan Šuvakov, licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). We selected 150 sets of initial conditions, integrated the trajectories, rotated the curves and resampled them for offline playback. [Orbit credits](Resources/Orbits.txt) match each display name to its catalogue ID and list earlier publications where applicable.
- **New Year** uses a separate [catalogue entry](script/new_year.csv). The build includes all three tracks and their light masks. To regenerate them, run `python3 script/make_new_year.py` with NumPy, SciPy and Pillow installed.
- **Numerical solver** adapted from Šuvakov’s `data/check_orbit.py` under the [MIT License](https://opensource.org/license/mit). The offline generator `script/make_orbits.py` retains the original copyright and license notice.

## Controls and settings

In the preview, click **Open Screen Saver Settings**, then select **ThreeBody** in System Settings. If it is missing, install the ThreeBody package first. The same command is available in the application menu.

The saver itself shows no controls. Settings provide visual mode, preset, speed, trails, glow, grid brightness, render quality, seed, and JSON import/export.

Preview shortcuts: Space pauses, N advances the scene, R restarts, F toggles fullscreen, D toggles diagnostics, H hides controls, and ⌘, opens settings. Locking and screensaver input remain controlled by macOS.

Randomize each start is enabled by default. Disable it to use a fixed seed. CLI seeds and exported replay configurations remain deterministic. Preview and saver store settings separately; transfer them with JSON export/import.

## Documentation

- [Development guide](docs/DEVELOPMENT.md): capture commands, architecture, rendering, physics, and scenes.
- [Releasing](docs/RELEASING.md): version policy, CI/CD, package layout, and signing status.
- [Changelog](CHANGELOG.md): changes starting with 0.1.0.
- [Product specification](SPECIFICATION.md): intended behavior and acceptance targets.
- [0.1.3 installed regression check](docs/validation/black-preview-0.1.3.md).
- [Historical acceptance report](docs/ACCEPTANCE.md) and [recorded evidence](docs/validation/README.md): measured results and outstanding checks.

The older `1.0.x` labels were internal development identifiers. Public versioning begins at `0.1.0`; historical evidence retains its original labels.
