#!/bin/bash
# Use a temporary package so models never appear in a distributable target.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
model=$(cd "${1:?Path to a local sample directory containing Hiyori.model3.json}" && pwd)
destination=${2:?Simulator destination, for example platform=iOS Simulator,name=iPhone 18 Pro}
mkdir -p "$root/.build"
work=$(mktemp -d "$root/.build/sim.XXXXXXXX")
trap 'rm -rf "$work"' EXIT
cp -R "$root"/{Package.swift,Sources,Tests} "$work"
ln -s "$root/Vendor" "$work/Vendor"
cd "$work"
cp -R "$model" Tests/FacetKitTests/Hiyori
sed -i '' 's/dependencies: \["FacetKit"\])/dependencies: ["FacetKit"], resources: [.copy("Hiyori")])/' Package.swift
cat >> Tests/FacetKitTests/Tests.swift <<'SWIFT'
#if os(iOS)
import UIKit
@Test @MainActor func simulatorFacetView() async throws {
    let url=try #require(Bundle.module.url(forResource:"Hiyori.model3",withExtension:"json",subdirectory:"Hiyori"))
    let asset=try await ModelAsset.load(from:url)
    let gpu=try #require(MTLCreateSystemDefaultDevice())
    print("GPU capabilities",gpu.name,gpu.supportsFamily(.apple4),gpu.areRasterOrderGroupsSupported)
    let model=try FacetModel(asset:asset)
    let animator=try FacetAnimator(model:model,asset:asset)
    #expect(animator.play("Idle"))
    let view=FacetMetalView(model:model)
    _=FacetMetalView(animator:animator)
    _=FacetView(animator:animator)
    let container=UIView(frame:CGRect(x:0,y:0,width:320,height:320))
    container.addSubview(view)
    view.frame=container.bounds
    let controller=UIHostingController(rootView:FacetView(model: model){_,dt in animator.advance(by:dt)})
    controller.loadViewIfNeeded()
    controller.view.frame=container.bounds
    controller.view.layoutIfNeeded()
    animator.advance(by:0.1)
    let d=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.bgra8Unorm,width:256,height:256,mipmapped:false)
    d.storageMode = .shared
    d.usage = .renderTarget
    let target=try #require(model.device.makeTexture(descriptor:d))
    try model.snapshot(to:target)
    var pixels=[UInt32](repeating:0,count:256*256)
    pixels.withUnsafeMutableBytes{ptr in
        target.getBytes(ptr.baseAddress!,bytesPerRow:256*4,from:MTLRegionMake2D(0,0,256,256),mipmapLevel:0)
    }
    #expect(pixels.contains{$0 != 0})
}
#endif
SWIFT
xcodebuild -scheme FacetKit -destination "$destination" -parallel-testing-enabled NO -derivedDataPath "$root/.build/SimTests" CODE_SIGNING_ALLOWED=NO -collect-test-diagnostics never SWIFT_STRICT_CONCURRENCY=complete SWIFT_TREAT_WARNINGS_AS_ERRORS=YES test
