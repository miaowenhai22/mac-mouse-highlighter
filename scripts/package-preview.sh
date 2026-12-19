#!/bin/bash
# Local trial only. No uploads, notarization, or replacement of installed apps.
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
out=$(mktemp -d "$HOME/Downloads/MouseHighlighter-preview.XXXXXX")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
app="Mac Cursor Highlighter Thingy.app"
name=MouseHighlighter-community-preview
bash scripts/run-tests.sh --overlay
xcodebuild -project "$root/MouseHighlighter.xcodeproj" -scheme MouseHighlighter \
  -configuration Release -derivedDataPath "$tmp/Derived" \
  CONFIGURATION_BUILD_DIR="$tmp/products" CODE_SIGNING_ALLOWED=NO \
  ONLY_ACTIVE_ARCH=YES ARCHS="$(uname -m)" build
mkdir "$tmp/package"
ditto "$tmp/products/$app" "$tmp/package/$app"
cp LICENSE "$tmp/package/"
codesign --force --deep --sign - "$tmp/package/$app"
codesign --verify --strict --deep "$tmp/package/$app"
ditto -c -k --sequesterRsrc "$tmp/package" "$out/$name.zip"
unzip -tq "$out/$name.zip"
hdiutil create -volname "$name" -srcfolder "$tmp/package" -format UDZO "$out/$name.dmg"
hdiutil verify "$out/$name.dmg"
cd "$out"
shasum -a 256 "$name.zip" "$name.dmg" > SHA256SUMS
shasum -a 256 -c SHA256SUMS
echo "$out"
open "$out"
