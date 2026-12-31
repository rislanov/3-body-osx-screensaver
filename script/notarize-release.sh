#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
source script/version.sh
pkg="dist/ThreeBody-$VERSION-macos-arm64.pkg"
result=$(mktemp "${RUNNER_TEMP:?}/notary.XXXXXX")
trap 'rm -f "$result"' EXIT
# The notary service issues tickets for the PKG and the two signed bundles inside.
rc=0
xcrun notarytool submit "$pkg" --apple-id "${APPLE_ID:?}" --team-id "${APPLE_TEAM_ID:?}" \
  --password "${APPLE_APP_SPECIFIC_PASSWORD:?}" --wait --timeout 45m --output-format json > "$result" || rc=$?
unset APPLE_ID APPLE_TEAM_ID APPLE_APP_SPECIFIC_PASSWORD
submission=$(plutil -extract id raw "$result")
status=$(plutil -extract status raw "$result" 2>/dev/null || echo Unknown)
printf 'Notarization %s: %s\n' "$submission" "$status"
[[ "$rc" == 0 && "$status" == Accepted ]] || exit 1
for item in "$pkg" dist/ThreeBodyPreview.app dist/ThreeBody.saver; do
  xcrun stapler staple "$item"
done
./script/package-zip.sh
