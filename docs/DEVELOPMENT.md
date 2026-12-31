# Development guide

See [README](../README.md) for prerequisites and build commands, and [RELEASING](RELEASING.md) for packaging.

## Local builds

The Codex Run action invokes `script/build_and_run.sh`. Use `./script/build.sh` to build without launching. With the optional Metal compiler installed, the build includes a compiled metallib. Otherwise it bundles the shader source for local runtime compilation. No third-party packages are required to run the app.

Run `./script/verify.sh` for GUI lifecycle and image checks. See the [specification](../SPECIFICATION.md), [historical acceptance report](ACCEPTANCE.md) and [black preview regression check](validation/black-preview-0.1.3.md) for earlier results.

## Reproduce and capture

```sh
open -n dist/ThreeBodyPreview.app --args --preset eight --seed 42 --size 1440x900
open -n dist/ThreeBodyPreview.app --args --preset choreography --seed 42
open -n dist/ThreeBodyPreview.app --args --preset new-year
open -n dist/ThreeBodyPreview.app --args --preset dragonfly --seed 42 --mode cinematic
open -n dist/ThreeBodyPreview.app --args --preset binary --seed 17 --mode cinematic
open -n dist/ThreeBodyPreview.app --args --preset eight --seed 42 --time 12 --size 1920x1200 --snapshot "$PWD/artifacts/eight.png"
open -n dist/ThreeBodyPreview.app --args --capture "$PWD/artifacts/visual" --size 1920x1200
open -n dist/ThreeBodyPreview.app --args --lifecycle-test --log "$PWD/artifacts/lifecycle.log"
open -n dist/ThreeBodyPreview.app --args --benchmark 60 --pixels 3840x2160 --log "$PWD/artifacts/benchmark.json"
```

`--capture` creates three real production-renderer PNGs plus a 40-second 1280×800/30fps H.264 movie. `--no-video` skips the movie. The movie requests transitions at 18 s and 28 s, switching to Cinematic in darkness at 29.5 s. Offline capture is **not** an FPS benchmark. The capture workflow searches an existing deterministic trajectory for a close-approach image; runtime scene startup never performs that search.

`--pixels` fixes the Metal surface size independently of the window's point size for benchmarks. Benchmark mode renders into an offscreen production texture even when the window is occluded; ordinary preview pauses when hidden. Results measure actual submitted frame cadence and GPU command duration, not a guarantee about physical display presentation. Benchmark runs include a three-second warmup. Full metadata and limitations are in [the acceptance report](ACCEPTANCE.md).

## Architecture

- `Sources/Core`: Double-precision dynamics, presets, bounded trail history, settings, camera and episode state. Foundation and CryptoKit; no UI/Metal dependency.
- `Sources/Rendering`: shared Metal renderer, shaders, native settings panel. RGBA16Float linear HDR intermediate, additive stars/trails, analytic line antialiasing, reduced-resolution separable bloom, SDR tone mapping and sRGB output with stationary dithering.
- `Sources/Saver`: thin `ScreenSaverView` subclass, one system animation callback, explicit draw into a paused `MTKView`, independent state per view.
- `Sources/Preview`: AppKit host, controls, production-renderer capture, benchmark and standalone bundle lifecycle harness.

GPU work is capped at three in-flight commands. Vertex buffers are reused; trails have at most 1,600 samples shared across the three stars. Render target replacement drains the queue. Stopping the saver gates late callbacks, clears the wall clock, drains submitted work, and releases the renderer and Metal view. A separate 0.5-second lifecycle check observes the bound engine process; it never drives rendering. Ended sessions cannot restart retained views. An independent preview detached during playback releases its renderer and can restart on reattachment. An explicit stop while detached cancels the restart. The solid background uses updateLayer() to avoid a bitmap backing store. Zero-size/no-window/no-drawable frames are skipped. Each display gets an independent scene.

On macOS 27.2.1, launching fullscreen can deliver an extra start to a running Settings preview. The preview remembers that engine separately from its own session. After a stop, it checks every 250 ms for up to one second for a matching fullscreen stop in the same process and an idle engine. The same window must be exposed for recovery. An occluded window waits for a visibility notification. A new start, another stop or a window change cancels the pending check. Only the normal ScreenSaverView timer drives frames. See the [installed trace](validation/0.3.1.md#installed-diagnosis-on-build-22).

The screen saver and ThreeBodyPreview request 30 FPS per view at all quality levels, on battery and AC. A separate frame pacer for each renderer skips extra on-screen draw requests and discards missed frames after a stall. Simulation advances by elapsed time. The physics step, offline snapshot sampling and 30 FPS video export are independent of the live frame limit.

In Auto, the installed saver divides 8.4 million pixels equally among multiple screens reported by AppKit. A view above its share renders at the reduced size. This also covers New Year, which skips the bloom passes. The estimate counts connected screens even when macOS runs the saver on only one. Low uses quarter-size bloom and limits each saver surface to the smaller of 2.1 million pixels and its display share. High renders at native resolution. The Preview window and offline captures keep their original resolution.

## Applying settings to the screen saver

**Apply to Screen Saver** atomically writes a snapshot with a new UUID to `~/Library/Application Support/studio.threebody.saver/applied-v1.json`. The saver resolves the account home because the system host runs in a container. It checks the snapshot on start, when reopening Options and every 120 frames. A retained view compares the stored settings and UUID, so native edits can refresh it even when the UUID stays the same.

If the file is missing, unreadable or invalid, playback can use the last readable Apply cached in `ScreenSaverDefaults`. Native edits associated with that UUID still win. Without a cached Apply the saver uses native settings, including the UUID of a previous edit if available. Options checks the live revision before and after saving. Only users with no known Apply revision and a confirmed absent file can save without a snapshot. Random orbit history stays separate.

The system host writes native edits to ScreenSaverDefaults. Preview cannot directly read preferences in Apple's sandbox. On start, on opening Options and after a verified edit, the saver shares the saved settings and revision on a dedicated, local named AppKit pasteboard. This leaves the general clipboard untouched. Preview checks this hint on launch, activation and opening Customize Animation. It accepts only a matching Apply revision, or an unversioned configuration before the first Apply. The hint is untrusted, never triggers Apply and contains no orbit history. The Preview app caches its last known configuration separately from a kept draft. If the session ends before Preview receives the changes, open Options again to send them. An open Preview sheet preserves edits and checks for conflicts before publishing.

Preview checks the snapshot after writing. The close prompt compares the draft to the values when the panel opened and to the last published snapshot, ignoring random seeds. Test Close, Escape, ⌘W and ⌘Q. Cancel must keep editing, Keep in Preview must leave the snapshot untouched and Apply must offer **Check in macOS**.

To test an installed build, apply **New Year**, quit Preview and start the saver. Change the scene to **Figure Eight** and quality to **Low** in Options. Quit the system panel, launch Preview and check both controls and the animation. With a kept draft, check **Load Saver**. Also change Options while Customize Animation is open and cancel the overwrite warning. Check the next saver run. Apply **New Year** again. Also try editing an Options window left open during Apply. It should reload the new values on the first conflicting edit. Check with the actual macOS host on each supported version because the standalone harness cannot verify its file permissions.

## Choreography playback

The 150 selected entries in `script/orbits.csv` are full choreographies from the [Three-Body Catalogue](https://github.com/suvakov/three-body-catalogue/tree/f1b85b8883e3b884a1753710277eda0fcc652ab0/data), volumes 01–09 and 11. ThreeBody supplies the display names and quarter turns for narrow shapes. Each is a numerical solution. Fixed-step live integration can drift before the first return.

Run `python3 script/make_orbits.py` to regenerate the committed resources offline. The Taylor solver checks closure, phase offsets and interpolation at midpoints. Each orbit occupies 96 KiB in Orbits.bin, in manifest order, with 12,288 equally timed little-endian Float32 coordinate pairs. Orbits.json includes the period, catalogue ID and SHA-256 per entry. Both bundles carry [attribution and original references](../Resources/Orbits.txt).

The catalogue keeps the manifest and a read-only file handle. Each draw reads one 96 KiB record at its own offset, verifies the digest and expands only that curve to Double. A damaged record is skipped before saving the draw. If no record loads after the remaining choices and a full round, the scene falls back to live Figure Eight.

Use `--preset choreography` to shuffle, or pass a manifest ID such as `dragonfly` or `star-knot` to start there. An episode lasts one period at the selected speed. Random starts draw from the remaining IDs, excluding the last ID on the first draw of each new round. The preview app and the saver store separate queues in their own defaults. On upgrade from 0.2.0, each stored random queue gains the 100 new IDs. Keep the original 50 IDs first in the manifest for this migration. System Settings previews, captures, benchmarks and fixed seeds use in-memory queues. JSON replay saves the current ID and the remaining choices alongside the seed.

Periodic Catmull–Rom interpolation evaluates one curve at offsets of 0, T/3 and 2T/3. Trails begin at the seeded starting positions and sample every 0.005 units. The Metal renderer draws only the segments traversed since the scene started. After T/3 the guide is complete. Camera scale fits the curve with room for drift and a ±2% zoom over 60 active seconds. Each episode selects one of five palettes from its replay seed without advancing the orbit generator. The shader uses the same colors for the stars, trails and grid. The nearest companion modulates each halo independently. The guide buffer changes at the dark midpoint of the transition. Invalid curves are skipped. If the catalogue is unavailable, Figure Eight provides live motion.

## Live physics and scenes

G = 1, masses = 1, unitless planar dynamics. Velocity Verlet, fixed step **1/2400**, CPU Double, Float only at the renderer boundary. One active display second maps to **0.18 simulation time units × speed**. An accumulator is capped at 0.09 simulation units / 216 steps per callback. Gaps above 250 ms discard wall-clock catch-up. Rendering interpolates the previous and current physical states. No artificial forces, walls, energy corrections, or velocity adjustments.

Reference `eight` uses the unsoftened inverse-square law. Its rounded initial conditions are the Simó fixture published by [Richard Montgomery at UCSC](https://people.ucsc.edu/~rmont/Nbdy/NbdyB.html). Period **6.32591398** is given in Figure 1 of [Chenciner & Montgomery, Annals of Mathematics 152 (2000), 881–901](https://arxiv.org/pdf/math/0011268). The UCSC fixture is the paper's configuration rotated by π. The return test allows 0.001 world units because the fixture is rounded and sampling uses a fixed step; this is not a claim of exact infinite periodicity.

Original curated configurations:

| ID | Character | Maximum active seconds |
|---|---|---:|
| `eight` | Reference figure eight, no softening | 150 |
| `ribbon` | Small velocity perturbation of the eight | 120 |
| `tide` | Perturbed exchange | 135 |
| `ember` | Stronger asymmetric exchange | 150 |
| `drift` | Chaotic perturbation | 165 |
| `binary` | Interacting close pair and companion | 180 |
| `satellite` | Wider companion | 180 |
| `exchange` | Eccentric hierarchical triple | 180 |

All except `eight` use Plummer softening ε = **0.055**, consistently in acceleration and potential energy. The seven artistic presets are original configurations here, not claimed published periodic orbits. Seed controls orientation and deterministic sequence, not a promise of unique mathematics. Auto avoids immediate repeats. Figure Eight restarts in finite episodes. A 1.8-unit deterministic warmup provides ten display-seconds-equivalent of initial history.

Trails are sampled every 12 physics steps (0.005 simulation units), in world coordinates; fade duration at 1× is 8–25 active seconds. At 0.5× / 2×, physical trail history lasts twice / half as long in display time. Trail density and lifetime are independent of the display frame rate.

Episodes fade out for 1.5 s, replace all state in darkness, and fade in for 1.5 s. Only three bodies are drawn. They end on duration, separation below 0.025, radius above 5.5, a star leaving the projected 87% composition envelope, non-finite state or normalized energy error above 0.002. Some binary/chaotic configurations reach a safety boundary before their nominal duration, particularly at 2×; this is an intentional safe exit, recorded by qualification tests. No escaping body is followed with unlimited zoom-out.

Camera center follows the center of mass slowly. Scale correction has an 8% outward / 22% inward hysteresis band and rate limits. Gravity Fabric is a decorative embedding of the summed potential with independent visual smoothing and bounded depth. It is not general relativity, and never feeds back into dynamics.


## Screen saver gallery thumbnail

`Resources/thumbnail.png` (480×312) and `thumbnail@2x.png` (960×624) provide the System Settings gallery artwork. The saver bundle declares `ScreenSaverThumbnail`; this is separate from the app icon and live preview. Regenerate the illustrative three-body figure eight with `swift script/make_thumbnail.swift Resources`. Package verification checks the metadata and both PNG dimensions.

## Browser demo

Run the static player locally with Python 3 from the repository root.

```sh
python3 script/build_web.py
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/site
```

Open [localhost:8000](http://localhost:8000/). Use the arrow keys or swipe to change paths, Space to pause and F for fullscreen where supported. The URL fragment selects the orbit, for example [Blue Morpho](https://rislanov.github.io/3-body-osx-screensaver/#blue-morpho). With Reduce Motion enabled, the player starts paused with a complete outline. Enabling it during playback pauses the scene at its current phase. Press Play to resume.

The exporter reads the eight IDs in `FEATURED`, verifies their SHA-256 digests and copies the original 12,288 little-endian float pairs per orbit. The web player uses the same periodic Catmull–Rom interpolation and one-third-period offsets as the saver. In normal playback the three stars start with empty trails and reveal only the segments they have traversed. Together they finish the outline after a third of a period. The player uses the native seed-42 palette.

The speed multiplier scales the same 0.18 simulation units per active second as the saver. The demo offers 1×, 2×, 5× and 10×. The gallery starts at 5×. A manual speed choice persists across scenes. A complete period takes `period / (0.18 * speed)` seconds. Automatic changes freeze motion for a 1.5-second fade out and a 1.5-second fade in, matching the saver. Manual selection and reduced motion skip the fades.

To regenerate the New Year assets, run `python3 script/make_new_year.py` with NumPy, SciPy and Pillow installed.

Select [New Year](https://rislanov.github.io/3-body-osx-screensaver/#new-year) to loop the tree at the native default of 2×, outside the eight-orbit rotation. On first selection, the player loads the native light mask and 24,000 interleaved samples of three independent paths. It interpolates linearly across the seam and keeps the camera drift continuous. The WebGL2 pass matches `newYearFragment` and outputs display RGB directly.

The WebGL2 player ports the Cinematic passes from `Sources/Rendering/Shaders.metal`. It uses the same camera drift, perspective, trail decay and proximity-dependent glow. Light accumulates in a linear RGBA16F target, followed by half-resolution bloom, tone mapping and sRGB encoding. The canvas is capped at about four megapixels. Canvas 2D approximates the lighting when WebGL2 or float targets are unavailable.

For a visual comparison, capture the native preview with `--preset dragonfly --mode cinematic --seed 42 --quality high --time 48 --size 960x600` at the default app settings (2× speed, 18-second trails, glow 1). Compare with `webgl(canvas)(scene(orbit, 0.5682303266525804, 48 * 0.36, 48, 960, 600))` on a 960×600 canvas using the first record from `loadOrbits()`. To compare a partially drawn orbit, replace 48 with 12 in both the native command and the two time arguments.

Run `node --test Tests/Web/orbits.mjs` with Node.js 22 or newer after exporting to check that the browser loader reproduces the source samples and preserves the center of mass, and to check the camera framing and trails.

The Orbit demo workflow runs the web tests on pull requests. It publishes only `build/site` to GitHub Pages on relevant changes to `main`. To check a deployment, load the direct link in a fresh tab, switch orbits, pause and resume, and try the mobile layout. The native release workflow remains separate.
