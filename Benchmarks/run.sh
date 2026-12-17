#!/bin/bash
set -euo pipefail
sdk=$(cd "$1" && pwd)
out=$(cd "$2" && pwd)
here=$(cd "$(dirname "$0")" && pwd)
native="$here/../Sources/FKNative"
args=(-O3 -std=c++17 -I"$native/include" -I"$sdk/Core/include" -I"$sdk/Framework/src")
clang++ "${args[@]}" ${FK_TEST_PORTABLE:+-DFK_TEST_PORTABLE} -fobjc-arc -c "$native/FKRenderer.mm" -o "$out/native.obj"
echo "module FKNative { umbrella \"$native/include\" export * }" > "$out/module.modulemap"
swiftc -swift-version 6 -O -whole-module-optimization -parse-as-library -I "$out" -module-name FacetBench -c "$here/../Sources/FacetKit/"*.swift "$here/Driver.swift" -o "$out/driver.obj"
clang++ "${args[@]}" -DCSM_TARGET_MAC_METAL -c "$here/Compare.mm" -o "$out/compare.obj"
swiftc "$out/driver.obj" "$out/compare.obj" "$out/native.obj" -lc++ "$out"/*.o "$sdk/Core/lib/macos/arm64/libLive2DCubismCore.a" -framework Metal -framework MetalKit -framework QuartzCore -framework Cocoa -o "$out/Compare"
shift 2
for file;do echo "$file"; "$out/Compare" "$file";done
