#!/bin/bash
# Local trial only. No uploads, notarization, or replacement of installed apps.
set -euo pipefail
cd "$(dirname "$0")/.."
name=MouseHighlighter-Community-Preview
app="$name.app"
out="$HOME/Downloads/$name"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bash scripts/run-tests.sh --overlay
xcodebuild -project MouseHighlighter.xcodeproj -scheme MouseHighlighter \
  -configuration Release -derivedDataPath "$tmp/Derived" \
  CONFIGURATION_BUILD_DIR="$tmp/products" CODE_SIGNING_ALLOWED=NO \
  PRODUCT_NAME="$name" PRODUCT_BUNDLE_IDENTIFIER=io.github.miaowenhai22.mousehighlighter.preview \
  MACOSX_DEPLOYMENT_TARGET=12.0 ONLY_ACTIVE_ARCH=NO ARCHS="x86_64 arm64" build
mkdir "$tmp/package" "$tmp/output"
ditto "$tmp/products/$app" "$tmp/package/$app"
cp LICENSE CHANGELOG.md "$tmp/package/"
cp LICENSE CHANGELOG.md "$tmp/package/$app/Contents/Resources/"
codesign --force --deep --sign - "$tmp/package/$app"
codesign --verify --strict --deep "$tmp/package/$app"
lipo "$tmp/package/$app/Contents/MacOS/$name" -verify_arch x86_64 arm64
ditto -c -k --sequesterRsrc "$tmp/package" "$tmp/output/$name.zip"
unzip -tq "$tmp/output/$name.zip"
hdiutil create -volname "$name" -srcfolder "$tmp/package" -format UDZO "$tmp/output/$name.dmg"
hdiutil verify "$tmp/output/$name.dmg"
cd "$tmp/output"
ditto "$tmp/package" .
shasum -a 256 "$name.zip" "$name.dmg" "$app/Contents/MacOS/$name" > SHA256SUMS
shasum -a 256 -c SHA256SUMS
# Preserve any previous local package.
if ! mkdir "$out"; then
    out=$(mktemp -d "$out.XXXXXX")
fi
ditto "$tmp/output" "$out"
echo "$out"
