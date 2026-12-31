# Changelog

[English](https://github.com/rislanov/3-body-osx-screensaver/blob/main/CHANGELOG.md) · [Русский](https://github.com/rislanov/3-body-osx-screensaver/blob/main/CHANGELOG_RU.md) · [Српски](https://github.com/rislanov/3-body-osx-screensaver/blob/main/CHANGELOG_SR.md)

Public versions follow MAJOR.MINOR.PATCH, starting at 0.1.0. Previous 1.0.x labels were internal development builds; historical evidence keeps those labels.

## [0.5.3] - 2026-12-31

- ThreeBodyPreview now picks up changes made in **Options** in System Settings. **Load Saver** lets you replace a separate draft with the last known screen saver settings. Preview asks before applying over newer changes.
- All quality modes are capped at 30 FPS per display. **Auto** reduces rendering resolution on multiple large displays. **High** keeps full resolution, and **Low** further limits GPU work.

## [0.5.2] - 2026-12-31

- The PKG checks for an older copy of ThreeBody still running before and after an upgrade. It can close an idle copy without restarting your Mac.
- A running screen saver now picks up changes from ThreeBodyPreview and Options. If the settings file is temporarily unavailable, ThreeBody keeps the last settings it read.

## [0.5.1] - 2026-12-31

- The installer now offers instructions in English, Russian and Serbian and a link to open **ThreeBodyPreview**.
- Use **Choose Screen Saver in macOS** to select ThreeBody and **Customize Animation** to edit a scene even if **Options** won’t open.
- **Apply to Screen Saver** is the default action. Changes take effect the next time the saver starts, even if you quit the app. Later edits in **Options** take precedence until you apply again.
- When you close the editor with unsaved changes, you can apply them or keep them in Preview. After saving, **Check in macOS** opens the system screen saver settings.

## [0.4.1] - 2026-12-31

- Sign the preview app, screen saver and installer with Developer ID. Require Apple notarization and verify the stapled tickets before publishing the PKG and ZIP.
- Add [New Year to the interactive web demo](https://rislanov.github.io/3-body-osx-screensaver/#new-year). The macOS scenes and settings are unchanged from 0.4.0.

## [0.4.0] - 2026-12-31

- Add **Scenes → New Year** to the macOS saver and preview. Three gold stars follow separate paths in orbit 21.542p1-D1-36-1 against a glowing evergreen.
- Keep the tree lit across repeated periods. The scene has its own framing and glow and leaves the 150-orbit shuffle unchanged.
- Add `--preset new-year`, offline trajectory samples, light masks and a preview GIF captured from Metal.
- Include the new resources in both bundles and verify them in the installer payload.

## [0.3.1] - 2026-12-31

- Advance after one full choreography period at the selected speed. Keep the same trajectories, random rounds and JSON replay format.
- Decode and verify the active orbit on demand. Reuse shared trail vertices and read samples directly from the ring buffer.
- Restore the System Settings preview when the host stops both views on fullscreen exit.
- Resume an active preview after window reattachment unless the host explicitly stopped it.
- Keep galleries online and ship a self-contained installation guide in the ZIP.
- Compare both visual modes in the README and document the fullscreen and preview investigations.

## [0.3.0] - 2026-12-31

- Add 100 choreographies and include them in the current shuffle without repeating previously shown orbits. A fixed seed produces a repeatable sequence within this version, but its order can differ from 0.2.0.
- Start in Cinematic with Choreography at 2× on first launch and Reset. Preserve saved settings on upgrade.
- Soften colored trails while keeping the stars and progressive outline at their previous brightness.

## [0.2.0] - 2026-12-30

- Default to Cinematic and Choreography on first launch and Reset. Add five replayable palettes, brighter contours, soft close-pass lighting and a slow zoom.
- Add Choreography with 50 precomputed orbits, progressive drawing and a shuffle that remembers the remaining orbits.
- Support seeded starting phases, JSON replay and `--preset dragonfly`. Keep the existing live preset sequence.
- Bundle the orbits and attribution with the preview and saver. Verify both during package checks.

## [0.1.3] - 2026-11-10

- Fix the Settings preview stopping when a later fullscreen ScreenSaverEngine session ends. Bind only an engine already running when the view starts.
- Use the module-qualified saver principal class to avoid the old global Objective-C class name.
- Document safe migration from a per-user bundle and verify the installed saver in Settings and two fullscreen sessions.

## [0.1.2] - 2026-11-10

- Add a custom figure-eight gallery thumbnail with three colored bodies, including a Retina asset, instead of the generic screen saver image.

## [0.1.1] - 2026-11-10

- Add an English “Open Screen Saver Settings” button, application menu command, and short setup instructions to the preview.
- Open the Screen Saver pane inside Wallpaper on macOS 26; keep the earlier destination for macOS 14–15.
- Leave screen saver selection and user settings under user control.

## [0.1.0] - 2026-11-10

- Establish public versioning in `VERSION` and an independent, increasing bundle build number in `BUILD_NUMBER` (11).
- Add GitHub Actions tests, native Apple Silicon builds, package validation, and tag-triggered GitHub Releases.
- Deliver a macOS installer PKG, a portable ZIP, and SHA-256 checksums.
- Document installation, development, release procedures, and the scope of historical validation.
- Include the existing live three-body simulation, two rendering modes, eight presets, randomized starts, deterministic replay, and lifecycle fixes.

Packages are unsigned installers containing ad-hoc-signed bundles, without notarization.
