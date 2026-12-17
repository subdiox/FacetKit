# Metal rendering

For a static model, load a `FacetModel` and pass it to `FacetView(model: model)`. For a live model, use the animator’s existing `player.model` to capture its current pose.

## Capture a frame

Use a single-sample BGRA8Unorm texture on the model’s Metal device. A snapshot waits for GPU completion. Use it for exports and diagnostics outside the live frame loop.

```swift
import FacetKit
import Metal

@MainActor
func snapshot(of model: FacetModel) throws -> MTLTexture {
    let descriptor = MTLTextureDescriptor.texture2DDescriptor(
        pixelFormat: .bgra8Unorm, width: 1024, height: 1024, mipmapped: false)
    descriptor.usage = [.renderTarget, .shaderRead]
    descriptor.storageMode = .shared
    guard let texture = model.device.makeTexture(descriptor: descriptor) else {
        throw ModelError.unavailableDevice
    }
    try FacetRenderer(model: model).snapshot(to: texture)
    return texture
}
```

For asynchronous submission use `renderer.render(to: texture)`. The returned command buffer has already been committed. A nil result can mean the texture is incompatible or no frame slot is free.

## Shaders

Use `bash Scripts/shaders.sh` before building to precompile the default macOS Apple GPU shaders with the installed Metal toolchain. This optional step writes a local header under Vendor. Runtime compilation remains available when that file is absent or stale. Check `model.usesOfflineShaders` at runtime.

## Geometry and textures

`model.drawable(_:)` and `offscreen(at:)` copy the current geometry and Core state for inspection. Avoid polling these large snapshots on the render path. Use `bind(_:at:)` for a same-device sampleable texture. Use `recreated(using:on:)` to rebuild on a different device and recreate the associated view and animator.

## Masks and temporary storage

For mask diagnostics, call `try model.configureMaskAtlas(side: 2048, columns: 4, highPrecision: true)`, then render and wait for completion. Inspect `maskAtlas` and `maskCell(drawable:)` before submitting the next frame. A side of zero restores automatic masking. Use `releaseRenderTargets()` to discard temporary textures between sessions.

[All guides](../README.md#documentation)
