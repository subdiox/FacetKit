import Foundation
import Metal

extension FacetAnimator {
  /// Load and bind one local model. The caller owns the returned playback state.
  public static func load(from url: URL, device: MTLDevice? = MTLCreateSystemDefaultDevice())
    async throws -> FacetAnimator
  {
    let asset = try await ModelAsset.load(from: url)
    try Task.checkCancellation()
    let model = try FacetModel(asset: asset, device: device)
    model.applyLayout()
    return try FacetAnimator(model: model, asset: asset)
  }
}

extension FacetMetalView {
  public convenience init(animator: FacetAnimator) {
    self.init(model: animator.model)
    update = { _, dt in animator.advance(by: dt) }
  }
}

extension FacetView {
  public init(animator: FacetAnimator, frameRate: Int = 120) {
    self.init(model: animator.model, frameRate: frameRate) { _, dt in animator.advance(by: dt) }
  }
}
