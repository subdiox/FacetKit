import FKNative
import Foundation
import Metal

public struct DrawableFlags: OptionSet, Sendable {
  public let rawValue: Int32
  public init(rawValue: Int32) { self.rawValue = rawValue }
  public static let visible = Self(rawValue: 1), visibilityChanged = Self(rawValue: 2),
    opacityChanged = Self(rawValue: 4), drawOrderChanged = Self(rawValue: 8),
    renderOrderChanged = Self(rawValue: 16), verticesChanged = Self(rawValue: 32),
    colorChanged = Self(rawValue: 64)
}
/// An owned snapshot of Core values before application style overrides.
public struct RenderNode: Sendable {
  public let owner: String?
  public let order, drawOrder, textureIndex, blend, constantFlags: Int
  public let flags: DrawableFlags
  public let opacity: Float
  public let multiply, screen: SIMD3<Float>
  public let masks: [Int]
  public let positions, uv: [SIMD2<Float>]
  public let indices: [UInt16]
}
extension FacetModel {
  public static var coreVersion: UInt32 { FKRenderer.coreVersion() }
  public static var latestMocVersion: UInt32 { FKRenderer.latestVersion() }
  public static func mocVersion(of data: Data) -> UInt32? {
    let v = FKRenderer.version(of: data)
    return v == 0 ? nil : v
  }
  public func parent(of part: String) -> String? {
    guard let i = partIDs.firstIndex(of: part) else { return nil }
    let j = nativeRenderer.parent(i)
    return partIDs.indices.contains(j) ? partIDs[j] : nil
  }
  public func offscreenIndex(of part: String) -> Int? {
    guard let i = partIDs.firstIndex(of: part) else { return nil }
    let j = nativeRenderer.partLayer(i)
    return j < 0 ? nil : j
  }
  public func parameterKind(_ id: String) -> Int? {
    parameterIDs.firstIndex(of: id).map { nativeRenderer.parameterKind($0) }
  }
  public func repeats(_ id: String) -> Bool {
    parameterIDs.firstIndex(of: id).map { nativeRenderer.repeating($0) } ?? false
  }
  public var repeatOverride: Bool? {
    get { nativeRenderer.globalRepeat < 0 ? nil : nativeRenderer.globalRepeat != 0 }
    set { nativeRenderer.globalRepeat = newValue.map { $0 ? 1 : 0 } ?? -1 }
  }
  public var cullingOverride: Bool? {
    get { nativeRenderer.globalCull < 0 ? nil : nativeRenderer.globalCull != 0 }
    set { nativeRenderer.globalCull = newValue.map { $0 ? 1 : 0 } ?? -1 }
  }
  public var tint: SIMD3<Float> {
    get { nativeRenderer.tintColor }
    set {
      if newValue.x.isFinite && newValue.y.isFinite && newValue.z.isFinite {
        nativeRenderer.tintColor = simd_clamp(newValue, .zero, .one)
      }
    }
  }
  /// In render-target pixels, top-left origin. Nil uses the entire target.
  public var viewport: CGRect? {
    get { nativeRenderer.viewport.isEmpty ? nil : nativeRenderer.viewport }
    set { nativeRenderer.viewport = newValue ?? .zero }
  }
  public func texture(at index: Int) -> MTLTexture? { nativeRenderer.image(index) }
  @discardableResult public func bind(_ texture: MTLTexture, at index: Int) -> Bool {
    nativeRenderer.bind(texture, slot: index)
  }
  public func releaseRenderTargets() { nativeRenderer.releaseTargets() }
  public func drawable(_ id: String) -> RenderNode? {
    drawableIDs.firstIndex(of: id).map { inspect($0) }
  }
  public func offscreen(at index: Int) -> RenderNode? {
    (0..<offscreenCount).contains(index) ? inspect(drawableIDs.count + index) : nil
  }
  private func inspect(_ i: Int) -> RenderNode {
    let n = nativeRenderer.node(i)
    func read<T>(_ channel: Int) -> [T] {
      if i >= drawableIDs.count && channel != 3 { return [] }
      let data = nativeRenderer.geometry(i, channel: channel)
      return data.withUnsafeBytes { bytes in
        stride(from: 0, to: bytes.count, by: MemoryLayout<T>.stride).map {
          bytes.loadUnaligned(fromByteOffset: $0, as: T.self)
        }
      }
    }
    let ids: [Int32] = read(3)
    return RenderNode(
      owner: partIDs.indices.contains(Int(n.owner)) ? partIDs[Int(n.owner)] : nil,
      order: Int(n.order), drawOrder: Int(n.drawOrder), textureIndex: Int(n.texture),
      blend: Int(n.blend), constantFlags: Int(n.flags), flags: .init(rawValue: n.changes),
      opacity: n.opacity, multiply: n.multiply, screen: n.screen, masks: ids.map(Int.init),
      positions: read(0), uv: read(1), indices: read(2))
  }
  public func pan(
    by distance: CGPoint, zoom factor: Float = 1, around focus: CGPoint = .zero,
    range: ClosedRange<Float> = 1...8, bounds: CGRect = CGRect(x: -1, y: -1, width: 2, height: 2)
  ) {
    guard range.lowerBound > 0, factor > 0, factor.isFinite else { return }
    let next = min(range.upperBound, max(range.lowerBound, zoom * factor))
    let scale = CGFloat(next / zoom)
    func axis(_ old: CGFloat, _ anchor: CGFloat, _ shift: CGFloat, _ lo: CGFloat, _ hi: CGFloat)
      -> CGFloat
    {
      let minOffset = 1 - hi * CGFloat(next)
      let maxOffset = -1 - lo * CGFloat(next)
      return minOffset > maxOffset
        ? (minOffset + maxOffset) / 2
        : min(maxOffset, max(minOffset, anchor + (old - anchor) * scale + shift))
    }
    offset = CGPoint(
      x: axis(offset.x, focus.x, distance.x, bounds.minX, bounds.maxX),
      y: axis(offset.y, focus.y, distance.y, bounds.minY, bounds.maxY))
    zoom = next
  }
}

extension FacetModel {
  /// Opt in to a readable grid of masks. Passing zero returns to automatic tile/texture masking.
  public func configureMaskAtlas(side: Int, columns: Int = 0, highPrecision: Bool = false) throws {
    guard nativeRenderer.configureAtlas(side, columns: columns, highPrecision: highPrecision) else {
      throw ModelError.unsupportedModel
    }
  }
  /// Read only after the corresponding command buffer completes and before submitting another frame.
  public var maskAtlas: MTLTexture? { nativeRenderer.maskAtlas }
  public func maskCell(drawable id: String) -> CGRect? {
    guard let i = drawableIDs.firstIndex(of: id) else { return nil }
    let rect = nativeRenderer.maskCell(i)
    return rect.isEmpty ? nil : rect
  }
  public func maskCell(offscreen index: Int) -> CGRect? {
    guard (0..<offscreenCount).contains(index) else { return nil }
    let rect = nativeRenderer.maskCell(drawableIDs.count + index)
    return rect.isEmpty ? nil : rect
  }
}

extension FacetModel {
  /// Recreate device-local objects without mutating the current model. Rebind any caller-supplied textures on the returned device.
  public func recreated(using asset: ModelAsset, on device: MTLDevice) throws -> FacetModel {
    let copy = try FacetModel(asset: asset, device: device)
    copy.zoom = zoom
    copy.offset = offset
    copy.projection = projection
    copy.opacity = opacity
    copy.tint = tint
    copy.viewport = viewport
    copy.anisotropy = anisotropy
    copy.premultipliedInput = premultipliedInput
    copy.repeatOverride = repeatOverride
    copy.cullingOverride = cullingOverride
    for id in copy.parameterIDs where parameterIDs.contains(id) {
      copy[parameter: id] = self[parameter: id]
    }
    for id in copy.partIDs where partIDs.contains(id) { copy[part: id] = self[part: id] }
    return copy
  }
}
