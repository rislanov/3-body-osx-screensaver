# Versioning and releases

## Version policy

`VERSION` is the single source for the public version, initially `0.1.0`. Use exactly `MAJOR.MINOR.PATCH`, without a prefix, leading zeros, or prerelease suffix. Both bundles' `CFBundleShortVersionString`, PKG metadata, archive names, and Git tags derive from it. Tags have the form `v0.1.0` and must match the file; mismatched tags fail before building.

`BUILD_NUMBER` supplies `CFBundleVersion`. Increase it for every distributed revision, including when resetting the public version. It starts at 11 because internal build 10 already existed. It is checked in rather than derived from CI run numbers, so local and CI builds have identical metadata. Supported values are 1–9999.

Use PATCH for fixes, MINOR for new functionality (and breaking changes during 0.x development), and MAJOR for the eventual stable 1.0 and later incompatible changes. Never move a published version tag; issue a new version. Earlier 1.0.x strings in validation records are historical internal labels, not public releases.

## CI and CD

`.github/workflows/ci.yml` runs on pull requests, pushes to `main`, `v*` tags, and manual dispatch. Its `macos-15` Apple Silicon job:

1. Validates metadata and native architecture; records the Xcode and Swift versions.
2. Runs release-mode core tests.
3. Builds both bundles and packages the PKG and ZIP.
4. Expands the PKG without installing it, checking versions, target paths, architecture, signatures, OS requirements, and checksums.
5. Uploads downloads and logs as workflow artifacts.

Pull requests, branch pushes and manual runs end with development artifacts. Only pushing a matching version tag triggers signing. A separate macOS job waits for approval of the `release` environment, checks that the tagged commit is on `main`, and signs the tested binaries. Only the final Ubuntu job has `contents: write`. It verifies the notarized downloads against their checksums and publishes them through a draft using `GITHUB_TOKEN`. A failed upload leaves a draft for retry. A published release cannot be overwritten by a retry.

The hosted runner is selected explicitly rather than using `macos-latest`; the runner's default Xcode can still change. Runner architecture is documented in [GitHub's runner reference](https://docs.github.com/en/actions/reference/runners/github-hosted-runners).

CI does not claim visual or installed-system-host validation. Run `./script/verify.sh` in a local graphical session for lifecycle and screenshot checks, then complete the manual checks in [ACCEPTANCE.md](ACCEPTANCE.md) separately.

## Publish a version

1. Update `VERSION` and increment `BUILD_NUMBER`. Prepare the English, Russian and Serbian documentation.

   - Finish pending translations of the README, galleries and installer pages.
   - Start each release note with `# ThreeBody VERSION`. Check that the English copy works as the ZIP installation guide. In new releases, link all three languages to the upgrade instructions in `docs/RELEASING.md#moving-from-a-per-user-installation` at the new tag.
   - Use the same release date in all three changelogs, for example `## [0.5.1] - 2026-12-31`.

2. Run the tag checks locally before creating the tag. Ordinary branch builds allow undated changelog entries. The last command checks the release dates without creating or pushing a tag.

   ```sh
   swift test -c release
   ./script/package.sh
   GITHUB_REF_TYPE=tag GITHUB_REF_NAME="v$(cat VERSION)" ./script/verify-package.sh
   ```

3. Commit and merge the changes to `main` and confirm CI is green.
4. Check the commit and version before pushing. Replace the example version with the new version. Repository rules restrict creation of `v*` tags to the owner and block updates and deletions.

   ```sh
   git tag -a v0.1.0 -m "ThreeBody 0.1.0"
   git push origin v0.1.0
   ```

5. In **Actions → CI and Release**, open the tag run. Check the commit SHA, workflow, signing scripts and build results before choosing **Review deployments → release → Approve and deploy**. This approves signing and automatic publication for that run. Reject unexpected requests. A rejected job or a failed signature, notarization or verification stops publication.

## Artifacts and installation

`./script/package.sh` creates `dist/ThreeBody-VERSION-macos-arm64.pkg`, `.zip`, and `.sha256`. `--no-build` reuses bundles only after checking versions and signatures. Diagnostic builds are rejected. Build outputs are ignored by Git.

The PKG is restricted to Apple Silicon and macOS 14+, installs system-wide, and uses the same script for `preinstall` and `postinstall`. Bundles are non-relocatable so upgrades target `/Applications/ThreeBodyPreview.app` and `/Library/Screen Savers/ThreeBody.saver` rather than copies elsewhere. Packaging and verification never install anything. The ZIP includes both bundles, license, credits, version files, changelog and the release notes as a standalone README. The image galleries stay online.

On a system-wide upgrade, the installer tries to unload the old ThreeBody module before replacing its files. The script runs the process checks as the console user. It requests a normal exit (SIGTERM) only for that user’s Apple `legacyScreenSaver` host with the exact system-wide ThreeBody executable mapped and no other detected saver. It skips locked sessions, open System Settings, a running ScreenSaverEngine, other target volumes and inconclusive checks. After file replacement the installer checks again in case a process restarted during the upgrade. It only requests another exit if the mapped ThreeBody executable has a different device or inode from the installed file. A missing or unrecognized path is skipped. The PKG can still install if the refresh is skipped. ZIP installation does not run this step.

To test an upgrade, load the old animation in System Settings, close it, install the PKG and apply a different scene in ThreeBodyPreview. Verify that the next fullscreen session shows the new scene without signing out. Confirm that the previous process exited and another loaded the updated system copy. Run `python3 Tests/Installer/test_preinstall.py` for simulated session and process checks.

The final Installer page explains how to select ThreeBody and apply settings. `verify-package.sh` compares the English, Russian and Serbian pages against `Resources/Installer`. Check that the localized page appears after installation. The package leaves the active saver and lock settings alone.

Test the **Open ThreeBodyPreview** link from the actual completion page. Verify that the new copy in Applications runs. Installer asks to close ThreeBodyPreview and System Settings if open. The link only activates Preview. If the link does not work, open the app in Applications.

To uninstall a system-wide installation, select another screen saver and remove only `/Library/Screen Savers/ThreeBody.saver` and `/Applications/ThreeBodyPreview.app`. Log out and back in if macOS still has the previous module loaded.

To check a download, put the PKG, ZIP and checksum file in one directory. Substitute the downloaded version below.

```sh
shasum -a 256 -c ThreeBody-0.5.1-macos-arm64.sha256
```

Checksums detect corruption. To verify the stapled ticket, run `xcrun stapler validate ThreeBody-0.5.1-macos-arm64.pkg` or use the same command on each extracted ZIP bundle.

## Signing and notarization

Keep the GitHub environment `release` restricted to tags matching `v*`, with the repository owner as required reviewer and administrator bypass disabled. Allow self-review so the owner can approve their own tag push. This requires a manual decision and does not provide independent two-person review. Protect the owner account and review changes to workflow files and scripts with care.

Store the following as **environment secrets** in `release`. Keep them out of repository variables, source files and logs.

- `APPLE_CERTIFICATE_P12` contains base64 of an encrypted PKCS#12 export with the Developer ID Application and Developer ID Installer identities and their intermediate CA.
- `APPLE_CERTIFICATE_PASSWORD` unlocks that export.
- `APPLE_TEAM_ID` identifies the team shared by both certificates.
- `APPLE_ID` and `APPLE_APP_SPECIFIC_PASSWORD` authenticate with Apple's notary service.

The signing step imports the identities into a temporary keychain, applies hardened runtime and secure timestamps, signs the installer, and removes the keychain. The next step submits the PKG, waits for an Accepted result, staples the tickets to the PKG and both bundles, and recreates the ZIP and checksums. The installer payload was packaged before stapling, so validate the PKG itself and the two bundles extracted from the ZIP. Verification checks the tickets after extraction and assesses the installer with Gatekeeper. For a rejected submission, use the submission ID from the job with `xcrun notarytool log` and your local credentials.

Development builds and the original 0.4.0 downloads have ad hoc bundle signatures and an unsigned installer. For a new signed release, test the downloaded files on a clean Mac and confirm that the installed saver runs in its system host. Keep Gatekeeper enabled.

## Moving from a per-user installation

**If ThreeBodyPreview reports two versions**, first check which copy is older. Leave both files in place while you check.

1. In Finder, press ⇧⌘G and paste `~/Library/Screen Savers`. Select **ThreeBody.saver** and press ⌘I to check the version. Repeat for `/Library/Screen Savers` without the tilde.
2. If the copy in your home folder is older and the system copy is 0.5.0 or newer, temporarily select another screen saver. Save your work, log out of macOS and log back in.
3. Before reopening ThreeBody, move only the older **ThreeBody.saver** from `~/Library/Screen Savers` to a backup folder outside both Screen Savers folders. Leave the system copy in place. Select ThreeBody again and apply your animation in ThreeBodyPreview.

If you cannot tell the copies apart, leave them in place. If the system copy is older, update it with the latest compatible PKG.

### Technical notes for maintainers

A running `legacyScreenSaver` process may retain the old module and its original bundle URL even after System Settings is closed. Moving `~/Library/Screen Savers/ThreeBody.saver` while that module is loaded can leave it unable to locate its resources, producing black output. The system-wide PKG leaves per-user copies and their hosts alone.

Keep the original path available during migration. On the development Mac, after the old per-user bundle had been backed up, a compatibility symlink from `~/Library/Screen Savers/ThreeBody.saver` to `/Library/Screen Savers/ThreeBody.saver` restored the existing host's resource access. This is one installed bundle with a second path, not a second binary copy. Do not overwrite an existing bundle or unrelated symlink blindly.

For a clean transition, finish work and log out/in after installing the system-wide package; remove only the compatibility link once the old host is gone, then select the system-wide ThreeBody if necessary. The installer skips per-user modules. Leave lock and security settings unchanged. Reopen System Settings to refresh a cached gallery thumbnail.

After migration, verify visible motion in System Settings and in a real fullscreen ScreenSaverEngine session. Package/signature checks and standalone preview rendering do not establish that the installed host is working.
