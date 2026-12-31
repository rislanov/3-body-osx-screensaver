# Why the screensaver went black

[English](ENGINEERING.md) · [Русский](ENGINEERING_RU.md) · [Српски](ENGINEERING_SR.md)

The captured frames showed all three stars. On the same Mac, at the same time, the fullscreen screensaver was black.

ThreeBody runs in two places. The preview app owns its window. The installed saver runs inside a macOS host that can keep a view alive after the user returns to the desktop. A snapshot from the renderer tells us what Metal drew. It takes a second launch in that host to find out what survived the first one.

## Follow a frame to the screen

The first symptom was a frozen image. Calling the renderer directly bypassed `MTKView.draw()` and kept returning the same drawable. Routing the system animation callback through the view's draw delegate restored motion. The regression check now records drawable IDs across five frames and requires more than one distinct ID.

Later, fullscreen output went black after a change to the bloom and HDR texture format. Reverting the format left the screen black. The built-in Flurry saver still worked, and a diagnostic build of ThreeBody captured correct frames from its own render targets. That narrowed the search to how those frames reached the screen.

The saver enables `presentsWithTransaction`. In the [Metal renderer](../Sources/Rendering/Renderer.swift), the transaction path commits the command buffer, waits until Metal schedules it, then calls `drawable.present()` on the thread that owns the Core Animation transaction. The first fullscreen launch worked.

The second one went black.

## Watch what happens after exit

The host was still rendering after the saver disappeared. During that faulty run its memory footprint grew from roughly 249 to 441 MB. Releasing the renderer and Metal view on stop and detach helped, but logs from the next two successful launches revealed a second problem. The host had restarted an old view alongside the new one.

The [saver view](../Sources/Saver/ThreeBodyView.swift) remembers the engine session that ended. A late callback for that session cannot recreate a renderer. On shutdown the view stops submitting frames, drains pending GPU work and releases its Metal resources.

After three exits, the host still occupied 81.8 MB, including 43.9 MB of Core Animation buffers. Even a solid background had a cost. Switching to `updateLayer()` and clearing owned layer contents removed the need for a bitmap backing store.

| Internal build | After three exits | After delayed cleanup |
| --- | ---: | ---: |
| 1.0.8 | 81.8 MB | Unmeasured |
| 1.0.9 | 25.0 MB | 17.6 MB |

The heap still contained two small saver views. It contained no ThreeBody renderer, scene or Metal view. That distinction shaped the [lifecycle test](../Sources/Preview/main.swift). It deliberately retains stopped views for 20 cycles and checks that their rendering resources disappear anyway.

## A preview can outlive a fullscreen session

A later regression turned the small System Settings preview black when fullscreen playback ended. The preview could report `isPreview == false` and attach to an engine launched after the preview started. When that engine quit, the preview shut down with it.

The fix was to capture engine identity only at view startup. A view that starts without an engine stays independent. In the installed 0.1.3 check, the preview kept moving after two fullscreen sessions. Comparing successive frames caught the difference between a visible image and a working animation.

## A second failure in 0.3.1

On macOS 27.2.1 the small preview went black after the second fullscreen exit with build 20. Restarting System Settings brought it back. A separate test reproduced a way to lose the preview by moving the view between windows. Build 21 passes that test and still releases resources on detach. The installed preview nevertheless went black after both subsequent fullscreen exits. During the second run, only the fullscreen view held an engine reference. The preview lost its renderer after exit.

We logged the callbacks on build 22. The running preview received a second start as fullscreen began. At exit the fullscreen view detached. Eleven milliseconds later the host stopped the preview too. Its window stayed visible, but the host never restarted the animation during the observation. Reopening the sheet only changed window visibility.

Build 23 still releases both renderers. It checks for a stop in another view tied to the same fullscreen session before restarting the independent preview. A second stop or a window change cancels recovery. The [0.3.1 report](validation/0.3.1.md) includes the timeline and test limits.

## Evidence and limits

The 1.0.x measurements come from a MacBook Air M4 running macOS 26.7.2. The 1.0.x numbers are historical development labels. The [original investigation](ACCEPTANCE.md#lifecycle-investigation-and-release-history) and [installed 0.1.3 regression check](validation/black-preview-0.1.3.md) cover different builds. Neither establishes long-run stability on the current release.

To repeat the local checks, run `./script/verify.sh` in a graphical session. For an installed check, confirm the host loaded the intended build, watch fullscreen motion, exit, check that the small preview still moves, and repeat. Record memory immediately after exit and again after cleanup. A standalone harness cannot observe what the system host displays.
