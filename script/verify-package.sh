#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"
source "$ROOT/script/version.sh"
NAME="ThreeBody-$VERSION-macos-arm64"
(cd dist && shasum -a 256 -c "$NAME.sha256")
WORK="$(mktemp -d "$ROOT/build/verify-package.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
ditto -x -k "dist/$NAME.zip" "$WORK/zip"
STAGE="$WORK/zip/$NAME"
cmp docs/RELEASE-NOTES.md "$STAGE/README.md"
cmp CHANGELOG.md "$STAGE/CHANGELOG.md"
cmp LICENSE "$STAGE/LICENSE"
cmp Resources/Orbits.txt "$STAGE/Resources/Orbits.txt"
[[ ! -e "$STAGE/docs" ]]
for PRODUCT in ThreeBodyPreview.app ThreeBody.saver; do
  codesign --verify --strict "$STAGE/$PRODUCT"
  diff -qr "dist/$PRODUCT" "$STAGE/$PRODUCT"
  if [[ "${1:-}" == --notarized ]]; then
    xcrun stapler validate "$STAGE/$PRODUCT"
  fi
done
pkgutil --expand-full "dist/$NAME.pkg" "$WORK/expanded"
python3 - "$WORK/expanded" <<'PY'
import os, pathlib, plistlib, struct, subprocess, sys
import xml.etree.ElementTree as ET
from datetime import datetime
root = pathlib.Path(sys.argv[1])
version = os.environ['VERSION']
release_date = None
for suffix in ('', '_RU', '_SR'):
    notes = pathlib.Path('docs', f'RELEASE-NOTES{suffix}.md')
    heading = notes.read_text(encoding='utf-8').partition('\n')[0]
    if heading.split()[:3] != ['#', 'ThreeBody', version]:
        sys.exit(f'{notes}: expected a heading starting with # ThreeBody {version}')
    if os.environ.get('GITHUB_REF_TYPE') == 'tag':
        changelog = pathlib.Path(f'CHANGELOG{suffix}.md')
        prefix = f'## [{version}]'
        entries = [line for line in changelog.read_text(encoding='utf-8').splitlines()
                   if line.startswith(prefix)]
        try:
            entry, = entries
            date = datetime.strptime(entry, prefix + ' - %Y-%m-%d').date()
        except ValueError:
            sys.exit(f'{changelog}: expected one dated entry: {prefix} - YYYY-MM-DD')
        if release_date and date != release_date:
            sys.exit(f'{changelog}: expected release date {release_date} for {version}')
        release_date = date
distribution = ET.parse(root / 'Distribution').getroot()
assert distribution.find('options').get('hostArchitectures') == 'arm64'
assert distribution.find('allowed-os-versions/os-version').get('min') == '14.0'
conclusion = distribution.find('conclusion')
assert conclusion.get('file') == 'Conclusion.html' and conclusion.get('mime-type') == 'text/html'
close = distribution.findall("pkg-ref[@id='studio.threebody.installer']/must-close/app")
assert sorted(app.get('id') for app in close) == ['com.apple.systempreferences', 'studio.threebody.preview']
for language in ('en', 'ru', 'sr'):
    relative = pathlib.Path(language + '.lproj', 'Conclusion.html')
    page = (root / 'Resources' / relative).read_text(encoding='utf-8')
    assert page == (pathlib.Path('Resources/Installer') / relative).read_text(encoding='utf-8')
    for label in ('href="threebodypreview://open"', 'ThreeBodyPreview', 'Choose Screen Saver in macOS',
                  'Other', 'Show All', 'Customize Animation', 'Apply to Screen Saver'):
        assert label in page
info = ET.parse(root / 'payload.pkg/PackageInfo').getroot()
scripts, = info.findall('scripts')
phases = ['postinstall', 'preinstall']
assert sorted(hook.tag for hook in scripts) == phases
assert all(hook.get('file') == './' + hook.tag for hook in scripts)
folder = root / 'payload.pkg/Scripts'
assert not folder.is_symlink() and sorted(f.name for f in folder.iterdir()) == phases
for script in folder.iterdir():
    assert not script.is_symlink() and script.is_file() and os.access(script, os.X_OK)
    assert script.read_bytes() == pathlib.Path('script/installer/preinstall').read_bytes()
    subprocess.run(['/bin/sh', '-n', str(script)], check=True)
assert info.get('version') == os.environ['VERSION']
assert info.get('install-location') == '/'
payload = root / 'payload.pkg/Payload'
for relative in ('Applications/ThreeBodyPreview.app', 'Library/Screen Savers/ThreeBody.saver'):
    bundle = payload / relative
    with (bundle / 'Contents/Info.plist').open('rb') as f:
        metadata = plistlib.load(f)
    assert metadata['CFBundleShortVersionString'] == os.environ['VERSION']
    assert metadata['CFBundleVersion'] == os.environ['BUILD_NUMBER']
    assert not (bundle / 'Contents/Resources/DiagnosticsEnabled.txt').exists()
    for asset in ('Sources/Core/Resources/Orbits.bin', 'Sources/Core/Resources/Orbits.json', 'Resources/Orbits.txt',
                  'Sources/Core/Resources/NewYear.bin', 'Resources/NewYear.png'):
        path = pathlib.Path(asset)
        assert (bundle / 'Contents/Resources' / path.name).read_bytes() == path.read_bytes()
    if bundle.suffix == '.app':
        assert metadata['CFBundleName'] == 'ThreeBodyPreview'
        assert metadata['CFBundleURLTypes'][0]['CFBundleURLSchemes'] == ['threebodypreview']
    if bundle.suffix == '.saver':
        assert metadata['ScreenSaverThumbnail'] == 'thumbnail.png'
        for name, dimensions in [('thumbnail.png', (480, 312)), ('thumbnail@2x.png', (960, 624))]:
            data = (bundle / 'Contents/Resources' / name).read_bytes()
            assert data[:8] == b'\x89PNG\r\n\x1a\n'
            assert struct.unpack('>II', data[16:24]) == dimensions
    subprocess.run(['codesign', '--verify', '--strict', str(bundle)], check=True)
    subprocess.run(['lipo', str(bundle / 'Contents/MacOS' / metadata['CFBundleExecutable']), '-verify_arch', 'arm64'], check=True)
print('Package payload, versions, architecture, signatures and checksums passed.')
PY
if [[ "${1:-}" == --notarized ]]; then
  xcrun stapler validate "dist/$NAME.pkg"
  pkgutil --check-signature "dist/$NAME.pkg" >/dev/null
  spctl --assess --type install "dist/$NAME.pkg"
fi
