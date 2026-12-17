import FKNative
import Foundation
import simd

public struct DisplayInfo: Decodable, Sendable {
  public struct Entry: Decodable, Sendable {
    public let id, name: String
    public let groupID: String?

    private enum CodingKeys: String, CodingKey {
      case id = "Id"
      case name = "Name"
      case groupID = "GroupId"
    }
  }
  public let parameters: [Entry]?
  public let parameterGroups: [Entry]?
  public let combinedParameters: [[String]]?
  public let parts: [Entry]?

  private enum CodingKeys: String, CodingKey {
    case parameters = "Parameters"
    case parameterGroups = "ParameterGroups"
    case combinedParameters = "CombinedParameters"
    case parts = "Parts"
  }
}
public struct UserData: Decodable, Sendable {
  public struct Entry: Decodable, Sendable {
    public let target, id, value: String

    private enum CodingKeys: String, CodingKey {
      case target = "Target"
      case id = "Id"
      case value = "Value"
    }
  }
  public let entries: [Entry]

  private enum CodingKeys: String, CodingKey {
    case entries = "UserData"
  }
}
extension ModelAsset {
  public func displayInfo() throws -> DisplayInfo? {
    guard let path = manifest.references.displayInfo, let data = files[path] else { return nil }
    return try JSONDecoder().decode(DisplayInfo.self, from: data)
  }
  public func userData() throws -> UserData? {
    guard let path = manifest.references.userData, let data = files[path] else { return nil }
    return try JSONDecoder().decode(UserData.self, from: data)
  }
}

public struct MeshStyle: Sendable {
  public var multiply, screen: SIMD3<Float>?
  public var cullBackFaces: Bool?
  public init(
    multiply: SIMD3<Float>? = nil, screen: SIMD3<Float>? = nil, cullBackFaces: Bool? = nil
  ) {
    self.multiply = multiply
    self.screen = screen
    self.cullBackFaces = cullBackFaces
  }
}

extension FacetModel {
  public var canvas: CGSize { nativeRenderer.canvas }
  public var drawableIDs: [String] { nativeRenderer.drawables }
  public var offscreenCount: Int { nativeRenderer.offscreenCount }
  public func setRepeat(_ id: String, enabled: Bool?) {
    if let i = parameterIDs.firstIndex(of: id) {
      nativeRenderer.setRepeat(i, mode: enabled.map { $0 ? 1 : 0 } ?? -1)
    }
  }
  public func keys(for id: String) -> [Float] {
    guard let i = parameterIDs.firstIndex(of: id) else { return [] }
    return nativeRenderer.keys(i).map(\.floatValue)
  }
  public func style(_ style: MeshStyle, part: String) {
    guard let i = partIDs.firstIndex(of: part) else { return }
    for index in nativeRenderer.descendants(i) { apply(style, index.intValue) }
  }
  public func style(_ style: MeshStyle, drawable: String) {
    if let i = drawableIDs.firstIndex(of: drawable) { apply(style, i) }
  }
  public func style(_ style: MeshStyle, offscreen: Int) {
    guard (0..<offscreenCount).contains(offscreen) else { return }
    apply(style, drawableIDs.count + offscreen)
  }
  private func apply(_ style: MeshStyle, _ index: Int) {
    let inherit = SIMD3<Float>(repeating: -1)
    nativeRenderer.setStyle(
      index, multiply: style.multiply ?? inherit, screen: style.screen ?? inherit,
      cull: style.cullBackFaces.map { $0 ? 1 : 0 } ?? -1)
  }
  /// Converts a top-left-origin viewport point to Cubism model coordinates.
  public func modelPoint(_ p: CGPoint, in size: CGSize) -> CGPoint? {
    let p = CGPoint(x: p.x - (viewport?.minX ?? 0), y: p.y - (viewport?.minY ?? 0))
    let size = viewport?.size ?? size
    guard size.width > 0, size.height > 0 else { return nil }
    if let m = projection {
      let a = m.columns.0
      let b = m.columns.1
      let c = m.columns.3
      let homography = simd_float3x3(
        columns: (SIMD3(a.x, a.y, a.w), SIMD3(b.x, b.y, b.w), SIMD3(c.x, c.y, c.w)))
      guard abs(homography.determinant) > 1e-9 else { return nil }
      let ndc = SIMD3<Float>(Float(2 * p.x / size.width - 1), Float(1 - 2 * p.y / size.height), 1)
      let hit = homography.inverse * ndc
      guard abs(hit.z) > 1e-9 else { return nil }
      return CGPoint(x: CGFloat(hit.x / hit.z), y: CGFloat(hit.y / hit.z))
    }
    let scale = canvas.height / (2 * CGFloat(zoom))
    return CGPoint(
      x: (2 * p.x / size.width - 1 - offset.x) * scale * size.width / size.height,
      y: (1 - 2 * p.y / size.height - offset.y) * scale)
  }
  public func applyLayout() {
    guard let l = manifest.layout else { return }
    if let width = l["Width"] { zoom = width * Float(canvas.height / canvas.width) / 2 }
    if let height = l["Height"] { zoom = height / 2 }
    let w = CGFloat(zoom) * canvas.width / canvas.height
    let h = CGFloat(zoom)
    var p = CGPoint.zero
    if let x = l["CenterX"] { p.x = CGFloat(x) }
    if let x = l["Left"] ?? l["X"] { p.x = CGFloat(x) + w }
    if let x = l["Right"] { p.x = CGFloat(x) - w }
    if let y = l["CenterY"] { p.y = CGFloat(y) }
    if let y = l["Top"] ?? l["Y"] { p.y = CGFloat(y) - h }
    if let y = l["Bottom"] { p.y = CGFloat(y) + h }
    offset = p
  }
}
