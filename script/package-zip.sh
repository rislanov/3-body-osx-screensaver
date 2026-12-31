#!/usr/bin/env bash
# Rebuild the ZIP and checksums after stapling without changing the signed PKG.
set -euo pipefail
cd "$(dirname "$0")/.."
source script/version.sh
NAME="ThreeBody-$VERSION-macos-arm64"
PACKAGE_WORK="$(mktemp -d "$PWD/build/zip.XXXXXX")"
trap 'rm -rf "$PACKAGE_WORK"' EXIT
STAGE="$PACKAGE_WORK/$NAME"
mkdir -p "$STAGE"
ditto dist/ThreeBodyPreview.app "$STAGE/ThreeBodyPreview.app"
ditto dist/ThreeBody.saver "$STAGE/ThreeBody.saver"
cp LICENSE CHANGELOG.md VERSION BUILD_NUMBER "$STAGE/"
mkdir -p "$STAGE/Resources"
cp Resources/Orbits.txt "$STAGE/Resources/"
cp docs/RELEASE-NOTES.md "$STAGE/README.md"
ditto -c -k --sequesterRsrc --keepParent "$STAGE" "dist/$NAME.zip"
(cd dist && shasum -a 256 "$NAME.pkg" "$NAME.zip" > "$NAME.sha256")
printf 'Created dist/%s.{pkg,zip,sha256}\n' "$NAME"
