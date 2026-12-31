# Recorded validation

[English](README.md) · [Русский](README_RU.md) · [Српски](README_SR.md)

The `1.0.x` names are historical internal development labels from before public versioning began at `0.1.0`. They have not been renamed or presented as new release measurements.

These files preserve results from the development Mac; they are not automatically regenerated badges or a claim that every platform passes.

- [0.3.1 checks](0.3.1.md) cover startup, trail geometry, playback, packaging and the installed build.
- [0.1.3 black-preview regression](black-preview-0.1.3.md): installed Settings preview and two user-confirmed fullscreen sessions.
- `core-tests-1.0.9.log`: 15 core tests, including randomized launch and deterministic replay.
- `lifecycle-1.0.9.log`: 20 bundle-harness cycles. This is not the system-host cycle count.
- `soak-1.0.9.json`: five-minute system-host observation, three starting seeds, and post-exit memory results.

Raw process dumps, memory graphs, installed bundles, and administrative power logs are intentionally local, ignored artifacts. Reproduce core tests with `swift test -c release` and the bundle harness with `./script/verify.sh`. System-host tests require an installed saver and manual lock/unlock observation; they are not performed by the verification script.

## 0.5.0 · Build 27 · macOS 27.2.1

- All 42 core tests passed with Swift 6.4.2 and swift-corelibs-xctest 6.3. The local Command Line Tools lacked the XCTest framework for `swift test`. The bundle harness completed 20 cycles and seven frame captures.
- **Apply to Screen Saver** in Preview saved New Year. A separate sandboxed test app with the host’s read access loaded the built saver, rendered a frame and showed New Year in Options. Figure Eight persisted across instances. Applying again while Options was open prevented the stale edit and reloaded New Year.
- PKG and ZIP verification passed. Each of the three instruction pages was displayed as a welcome page in a test copy of Installer. The package’s conclusion reference and localized files were checked by expansion.
- Upgraded 0.4.0 through Installer with ThreeBody already selected. All three steps fit on the English completion screen without scrolling. In System Settings, finding ThreeBody required selecting **Custom**, scrolling to **Other**, clicking **Show All** and scrolling again.
- Applied Figure Eight, Gravity Fabric and 1× in ThreeBodyPreview and quit the app. The system’s full-screen preview showed the figure eight with a grid. After reopening System Settings, **Options** showed all three values.
- In ThreeBodyPreview, **Done** alone changed only the preview. After **Apply to Screen Saver** and quitting the app, the next full-screen system preview showed New Year again. The original Cinematic mode, 2× speed and five-minute delay were restored or preserved.
- The System Settings preview sometimes showed the old scene or went black, and **Options** sometimes failed to open. Clicking the black preview still launched the updated scene full screen without restarting System Settings.

This run did not cover a clean install, [idle activation or locking](../DEVELOPMENT.md#applying-settings-to-the-screen-saver), the Russian or Serbian completion screen after installation, or macOS 14–26. These local builds lack Developer ID signing and notarization.

## 0.5.1 · Build 28 · macOS 27.2.1

- All 45 core tests passed with Swift 6.4.2 and swift-corelibs-xctest 6.3. The standalone harness completed 20 cycles and seven captures. Package checks passed for the PKG and ZIP, including all three localized completion pages, the launch link, Preview’s URL scheme and the release notes.
- In ThreeBodyPreview, changing speed to 1× and pressing ⌘Q displayed the warning. Cancel returned to editing. Escape displayed the same choices. Keep in Preview retained 1× and left the applied 2× file byte-for-byte unchanged. Reopening and closing the panel with no new edits did not prompt again.
- Upgraded 0.5.0 in Installer. Both installed bundles matched build 28, and the applied file was unchanged. The English completion page fit without scrolling. **Open ThreeBodyPreview** launched the copy in Applications. A second click left one instance running.
- Followed **Choose Screen Saver in macOS → Custom → Other → Show All**, scrolled again and confirmed the existing ThreeBody selection. **Customize Animation** kept the separate draft. Close prompted and Cancel returned to editing. Applied Figure Eight, Gravity Fabric and 1×. **Check in macOS** opened the Screen Saver panel. Quit Preview. The first full-screen frames still showed New Year. The thumbnail went black. Clicking it again showed the new animation with the grid. Preview retained all three values after relaunch.
- Quit System Settings and restored New Year via the ⌘W prompt and **Apply to Screen Saver**. **Check in macOS** showed the tree immediately. With Preview closed, native Options confirmed New Year, Cinematic and 2×. ThreeBody remained selected with a five-minute delay.

This was a local development upgrade. Clean installation, idle activation, other macOS versions and the Russian and Serbian completion screens after installation were not tested.

After the installed walkthrough, a review clarified the installer and app messages, including guidance for missing, outdated and mixed installations. All 46 core tests, 20 lifecycle cycles and seven captures passed on the revised build. The revised wording was not tested in a second system-wide upgrade.
