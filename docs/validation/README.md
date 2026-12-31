# Recorded validation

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

## Development after 0.5.2 · Options and two displays

On an M4 running macOS 27.2.1 with AC power, 56 core tests passed with Swift 5.8.1 and swift-corelibs-xctest 5.8. The installed Command Line Tools could not supply the SDK PlatformPath for `swift test`. Five installer tests, 20 lifecycle cycles, seven frame captures and development package checks passed.

A separate sandboxed test host loaded the saver using isolated settings. A native Options edit from New Year / Auto to Figure Eight / Low survived the host quitting. A cold launch of Preview showed the new values in the controls and renderer. A new Apply revision superseded the edit. With Preview's settings sheet open, changing Options and cancelling the overwrite warning left the Apply file unchanged. **Load Saver** then retrieved Figure Eight / Low.

Two simultaneous development saver views on separate displays used 3420×2214 and 3840×2160 backing pixels to model a scaled Retina screen and a 4K monitor. Both builds used the same compiler, seed 42, Cinematic, 2× speed, two seconds of warmup and eight seconds of sampling per scene. The harness drove both views at the requested interval. The table shows one paired run. The sum of Metal command durations can include overlapping work on independent queues.

| Scene | Build | Submitted FPS per view | Total output pixels per frame | Sum of GPU command durations per second |
| --- | --- | ---: | ---: | ---: |
| New Year | 0.5.2 | 60.1 | 15.87 M | 697 ms |
| New Year | Development | 30.0 | 8.40 M | 213 ms |
| Choreography | 0.5.2 | 60.1 | 15.87 M | 1007 ms |
| Choreography | Development | 30.1 | 8.40 M | 541 ms |

The development drawables measured 2547×1648 and 2732×1537. The 95th percentile harness callback interval was about 41 ms for a 33 ms target. Measurements vary with GPU power state. The harness does not establish visible smoothness, energy savings or behavior in Apple's actual fullscreen host on macOS 26.2.

### 30 FPS limit across quality levels

A follow-up build caps live playback at 30 FPS per view. On the same M4, the two-view harness drove New Year in High at 3420×2214 and 3840×2160. Each view submitted 180 frames in six seconds at 120 Hz input, 180 at 60 Hz and 177 at 30 Hz. Switching High → Auto → Low → High kept the 1/30-second request throughout and restored the second surface to 3840×2160.

In the 1280×720 offscreen Preview benchmark, High previously ran at 59.97 FPS. With the limit, four-second samples rounded to 30.0 FPS for High, Auto and Low. The benchmark now starts timing on the first measured frame and counts subsequent frames, avoiding a one-frame bias in short samples. All 58 core tests, 20 lifecycle cycles, seven captures and package checks passed. These tests used development bundles outside the system fullscreen host.

## 0.5.3 · Build 30 · macOS 27.2.1

After review, 63 core tests and five simulated installer tests passed locally. The lifecycle harness passed 20 cycles, including Options → Preview and a subsequent Apply. The release package checks passed with the version tag and dated changelogs.

In an isolated two-process test a sandboxed host loaded the saver. The test selected Figure Eight and Low in Options and quit the host. A cold Preview launch showed both changes in the controls and renderer. Clicking **Apply to Screen Saver** with New Year and Auto restored those values in a new host. **Keep in Preview** preserved a separate Chaotic / High draft across relaunch. **Load Saver** restored Figure Eight / Low. In another run the test changed Options while Preview’s settings sheet was open, cancelled the overwrite warning and loaded the newer settings.

A regression test reproduced a drop to 150 accepted frames out of 300 when 30 Hz callbacks alternated between early and late by 4 or 6 ms. The revised pacer accepted 300 in both tests. It still limited 60 and 120 Hz callbacks to 300 frames in ten seconds.

Two independent saver views ran on separate displays on the M4 with AC power. The test used Cinematic, 2× speed, seed 42 and Auto. After a three-second warmup, a passive main run loop observer sampled each view’s submitted frame counter for 60 seconds per scene. Only the ScreenSaverView timers drove frames. The intervals below measure when the observer detected new submissions. They do not measure physical scanout.

| Scene | Backing pixels | Rendered pixels | Frames | FPS | p95 interval | p95 GPU time | Gaps over 50 ms |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |
| Choreography | 3420×2214 | 2547×1648 | 1800 | 29.99 | 36.23 ms | 14.61 ms | 0 |
| Choreography | 3840×2160 | 2732×1537 | 1800 | 29.99 | 36.23 ms | 13.34 ms | 0 |
| New Year | 3420×2214 | 2547×1648 | 1800 | 29.99 | 36.39 ms | 11.63 ms | 0 |
| New Year | 3840×2160 | 2732×1537 | 1800 | 29.99 | 36.39 ms | 12.05 ms | 0 |

A separate stress test also called each view’s animation method from a second timer. Each view still submitted 1799–1800 frames in a minute. This checks the frame cap under extra callbacks.

The test used locally built bundles and isolated preferences. Apple's fullscreen host, an actual upgrade on macOS 26.2, login-session changes and unplugging a running display remain unverified.
