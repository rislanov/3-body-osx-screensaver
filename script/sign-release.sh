#!/usr/bin/env bash
# Sign an already verified build on a disposable macOS runner.
set -euo pipefail
cd "$(dirname "$0")/.."
source script/version.sh
: "${RUNNER_TEMP:?}" "${APPLE_CERTIFICATE_P12:?}" "${APPLE_CERTIFICATE_PASSWORD:?}"
[[ "${APPLE_TEAM_ID:?}" =~ ^[A-Z0-9]{10}$ ]]

work=$(mktemp -d "$RUNNER_TEMP/threebody.XXXXXX")
keychain="$work/signing.keychain-db"
cleanup() {
  security delete-keychain "$keychain" >/dev/null 2>&1 || true
  rm -rf "$work"
}
trap cleanup EXIT
password=$(openssl rand -hex 32)
security create-keychain -p "$password" "$keychain"
security set-keychain-settings -lut 1800 "$keychain"
security unlock-keychain -p "$password" "$keychain"
printf '%s' "$APPLE_CERTIFICATE_P12" | base64 -D > "$work/signing.p12"
security import "$work/signing.p12" -k "$keychain" -P "$APPLE_CERTIFICATE_PASSWORD" \
  -T /usr/bin/codesign -T /usr/bin/productsign >/dev/null
rm "$work/signing.p12"
unset APPLE_CERTIFICATE_P12 APPLE_CERTIFICATE_PASSWORD
security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k "$password" "$keychain" >/dev/null
unset password
# Codesign resolves the intermediate CA through the search list.
if [[ "${GITHUB_ACTIONS:-}" == true ]]; then
  security list-keychains -d user -s "$keychain"
fi

identity() {
  security find-identity -v -p basic "$keychain" |
    awk -F '"' -v kind="Developer ID $1: " -v team=" ($APPLE_TEAM_ID)" '
      index($2,kind)==1 && substr($2,length($2)-length(team)+1)==team {print $2; count++}
      END {if (count!=1) exit 1}'
}
application=$(identity Application)
installer=$(identity Installer)
for bundle in dist/ThreeBodyPreview.app dist/ThreeBody.saver; do
  codesign --force --timestamp --options runtime --keychain "$keychain" --sign "$application" "$bundle"
  codesign --verify --strict -R="anchor apple generic and certificate leaf[subject.OU] = \"$APPLE_TEAM_ID\" and certificate leaf[field.1.2.840.113635.100.6.1.13] exists" "$bundle"
  details=$(codesign -dv --verbose=4 "$bundle" 2>&1)
  grep -q 'flags=.*runtime' <<< "$details"
  grep -q '^Timestamp=' <<< "$details"
done

./script/package.sh --no-build
pkg="dist/ThreeBody-$VERSION-macos-arm64.pkg"
productsign --timestamp --keychain "$keychain" --sign "$installer" "$pkg" "$work/signed.pkg" >/dev/null
signature=$(pkgutil --check-signature "$work/signed.pkg")
grep -Fq "$installer" <<< "$signature"
mv "$work/signed.pkg" "$pkg"
