#!/bin/bash
set -euo pipefail
core=$(cd "${1:?Pass the Core directory from your licensed Native SDK}" && pwd)
cd "$(dirname "$0")/.."
mkdir -p Vendor
tmp=$(mktemp -d "$PWD/Vendor/tmp.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
for platform in macos simulator; do
  if [[ $platform == macos ]]; then
    dirs=("$core/lib/macos/arm64" "$core/lib/macos/x86_64")
  else
    dirs=("$core/lib/ios/Release-iphonesimulator-arm64" "$core/lib/ios/Release-iphonesimulator-x86_64")
  fi
  mkdir "$tmp/$platform"
  lipo -create "${dirs[0]}/libLive2DCubismCore.a" "${dirs[1]}/libLive2DCubismCore.a" -output "$tmp/$platform/libLive2DCubismCore.a"
done
xcodebuild -create-xcframework -library "$tmp/macos/libLive2DCubismCore.a" -headers "$core/include" -library "$tmp/simulator/libLive2DCubismCore.a" -headers "$core/include" -library "$core/lib/ios/Release-iphoneos/libLive2DCubismCore.a" -headers "$core/include" -output "$tmp/FKCore.xcframework"
test ! -e Vendor/FKCore.xcframework || { echo "Move the existing Vendor/FKCore.xcframework before updating."; exit 1; }
mv "$tmp/FKCore.xcframework" Vendor/
