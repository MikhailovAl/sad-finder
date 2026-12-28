#!/bin/bash
# Builds sad-finder.app and SadFinder.zip in dist/.
# Set SIGN_ID to sign with your own certificate, or ARCHS to build for one architecture only.
set -euo pipefail
cd "$(dirname "$0")"

build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
app="$build/sad-finder.app"
binary="$app/Contents/MacOS/SadFinder"
iconset="$build/AppIcon.iconset"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$iconset" dist

# Universal binary
read -ra archs <<<"${ARCHS:-arm64 x86_64}"
pids=()
for arch in "${archs[@]}"; do
  swiftc -O -swift-version 5 -target "$arch-apple-macos15.0" -module-name SadFinder Sources/*.swift -o "$build/$arch" &
  pids+=($!)
done
for pid in "${pids[@]}"; do wait "$pid"; done
lipo -create "${archs[@]/#/$build/}" -output "$binary"

# Icon
"$binary" --render-app-icon "$build/icon.png"
for size in 16 32 128 256 512; do
  sips -z $size $size "$build/icon.png" --out "$iconset/icon_${size}x${size}.png" >/dev/null
  sips -z $((size * 2)) $((size * 2)) "$build/icon.png" --out "$iconset/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$iconset" -o "$app/Contents/Resources/AppIcon.icns"

# Bundle
cp Resources/Info.plist "$app/Contents/"
codesign --force --sign "${SIGN_ID:--}" --options runtime "$app" 2>/dev/null
codesign --verify --strict "$app"
rm -rf "dist/sad-finder.app" dist/SadFinder.zip
cp -R "$app" dist/
ditto -c -k --norsrc --noextattr --keepParent "$app" dist/SadFinder.zip
echo "Built dist/sad-finder.app and dist/SadFinder.zip"
