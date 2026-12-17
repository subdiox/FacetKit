import FKNative
import MetalKit

/// Submits a model to a Metal target. Mutate model state only on the main actor.
@MainActor public final class FacetRenderer {
  public let model: FacetModel

  public init(model: FacetModel) { self.model = model }

  /// Returns nil when no frame slot is free or the target is incompatible.
  /// The returned command buffer has already been committed.
  @discardableResult
  public func render(
    to target: MTLTexture, drawable: CAMetalDrawable? = nil,
    deadline: CFTimeInterval = 0
  ) -> MTLCommandBuffer? {
    guard target.device.registryID == model.device.registryID,
      target.pixelFormat == .bgra8Unorm, target.sampleCount == 1,
      target.usage.contains(.renderTarget) || target.usage.isEmpty,
      target.textureType == .type2D, target.storageMode != .memoryless,
      drawable.map({ $0.texture === target }) ?? !target.isFramebufferOnly
    else { return nil }
    let pass = MTLRenderPassDescriptor()
    pass.colorAttachments[0].texture = target
    pass.colorAttachments[0].loadAction = .clear
    pass.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 0)
    pass.colorAttachments[0].storeAction = .store
    return model.nativeRenderer.render(pass, drawable: drawable, deadline: deadline)
  }

  public func snapshot(to texture: MTLTexture) throws {
    guard let command = render(to: texture) else { throw ModelError.unavailableDevice }
    command.waitUntilCompleted()
    if let error = command.error { throw error }
  }
}
