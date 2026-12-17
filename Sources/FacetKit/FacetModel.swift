import FKNative
import Foundation
import MetalKit

public enum ModelError: Error, Sendable {
  case invalidPath(String)
  case unsupportedModel, unavailableDevice, invalidMotion, invalidPhysics
}

/// CPU-only asset data. Loading never transfers a Metal object between isolation domains.
public struct ModelAsset: Sendable {
  public struct Manifest: Decodable, Sendable {
    public struct File: Decodable, Sendable {
      public let file: String
      public var name: String?
      public var fadeInTime: Double?
      public var fadeOutTime: Double?
      public var sound: String?

      private enum CodingKeys: String, CodingKey {
        case file = "File"
        case name = "Name"
        case fadeInTime = "FadeInTime"
        case fadeOutTime = "FadeOutTime"
        case sound = "Sound"
      }
    }
    public struct References: Decodable, Sendable {
      public let moc: String
      public let textures: [String]
      public var motions: [String: [File]]?
      public var expressions: [File]?
      public var physics: String?
      public var pose: String?
      public var userData: String?
      public var displayInfo: String?

      private enum CodingKeys: String, CodingKey {
        case moc = "Moc"
        case textures = "Textures"
        case motions = "Motions"
        case expressions = "Expressions"
        case physics = "Physics"
        case pose = "Pose"
        case userData = "UserData"
        case displayInfo = "DisplayInfo"
      }
    }
    public struct Group: Decodable, Sendable {
      public let name: String
      public let ids: [String]
      public let target: String

      private enum CodingKeys: String, CodingKey {
        case name = "Name"
        case ids = "Ids"
        case target = "Target"
      }
    }
    public struct Area: Decodable, Sendable {
      public let name: String
      public let id: String

      private enum CodingKeys: String, CodingKey {
        case name = "Name"
        case id = "Id"
      }
    }
    public let references: References
    public var layout: [String: Float]?
    public var groups: [Group]?
    public var hitAreas: [Area]?

    private enum CodingKeys: String, CodingKey {
      case references = "FileReferences"
      case layout = "Layout"
      case groups = "Groups"
      case hitAreas = "HitAreas"
    }
  }
  public let manifest: Manifest
  public let manifestData: Data
  public let files: [String: Data]

  public init(contentsOf url: URL) throws {
    guard url.isFileURL else { throw ModelError.invalidPath(url.absoluteString) }
    let root = url.deletingLastPathComponent().resolvingSymlinksInPath()
    try self.init(manifestData: Data(contentsOf: url)) { path in
      let child = root.appendingPathComponent(path).standardizedFileURL.resolvingSymlinksInPath()
      guard child.pathComponents.starts(with: root.pathComponents) else {
        throw ModelError.invalidPath(path)
      }
      return try Data(contentsOf: child)
    }
  }
  public init(manifestData: Data, read: (String) throws -> Data) throws {
    self.manifestData = manifestData
    let manifest = try JSONDecoder().decode(Manifest.self, from: manifestData)
    let refs = manifest.references
    let optional = [refs.physics, refs.pose, refs.userData, refs.displayInfo].compactMap { $0 }
    let animations = (refs.motions ?? [:]).values.flatMap { $0 } + (refs.expressions ?? [])
    let paths = [refs.moc] + refs.textures + optional + animations.map(\.file)
    var files = [String: Data]()
    for path in Set(paths) {
      try Task.checkCancellation()
      guard !path.isEmpty, !path.hasPrefix("/"), !path.split(separator: "/").contains("..") else {
        throw ModelError.invalidPath(path)
      }
      files[path] = try read(path)
    }
    self.manifest = manifest
    self.files = files
  }

  public static func load(from url: URL) async throws -> Self {
    try Task.checkCancellation()
    let work = Task.detached(priority: .userInitiated) { try Self(contentsOf: url) }
    return try await withTaskCancellationHandler {
      try await work.value
    } onCancel: {
      work.cancel()
    }
  }
}

@MainActor public final class FacetModel {
  public let device: MTLDevice
  public let manifest: ModelAsset.Manifest
  let nativeRenderer: FKRenderer
  private let parameters: [String: Int]
  private let parts: [String: Int]
  private var virtualParameters: [String: Float] = [:]
  public var parameterIDs: [String] { nativeRenderer.parameters }
  public var partIDs: [String] { nativeRenderer.parts }
  /// A custom clip-space matrix replaces zoom and offset until cleared.
  public var projection: simd_float4x4? {
    didSet {
      nativeRenderer.customProjection = projection != nil
      nativeRenderer.projection = projection ?? matrix_identity_float4x4
    }
  }
  public var premultipliedInput: Bool {
    get { nativeRenderer.premultipliedInput }
    set { nativeRenderer.premultipliedInput = newValue }
  }
  public var anisotropy: Int {
    get { nativeRenderer.anisotropy }
    set { nativeRenderer.anisotropy = newValue }
  }
  public var opacity: Float {
    get { nativeRenderer.opacity }
    set { if newValue.isFinite { nativeRenderer.opacity = min(1, max(0, newValue)) } }
  }
  public func limits(for id: String) -> SIMD3<Float> {
    parameters[id].map { nativeRenderer.limits($0) } ?? .zero
  }
  public var zoom: Float {
    get { nativeRenderer.zoom }
    set { if newValue.isFinite && newValue > 0 { nativeRenderer.zoom = newValue } }
  }
  public var offset: CGPoint {
    get { nativeRenderer.offset }
    set { if newValue.x.isFinite && newValue.y.isFinite { nativeRenderer.offset = newValue } }
  }
  public convenience init(
    asset: ModelAsset, generateMipmaps: Bool = false, allocator: ModelAllocator? = nil,
    device: MTLDevice? = MTLCreateSystemDefaultDevice()
  ) throws {
    guard let device else { throw ModelError.unavailableDevice }
    let loader = MTKTextureLoader(device: device)
    let refs = asset.manifest.references
    let textures = try refs.textures.map { path in
      guard let bytes = asset.files[path] else { throw ModelError.invalidPath(path) }
      return try loader.newTexture(
        data: bytes, options: [.SRGB: false, .generateMipmaps: NSNumber(value: generateMipmaps)])
    }
    guard let data = asset.files[refs.moc],
      let nativeRenderer = FKRenderer(
        device: device, moc: data, textures: textures, allocate: allocator?.allocate,
        releaseMemory: allocator?.release)
    else { throw ModelError.unsupportedModel }
    self.init(renderer: nativeRenderer, device: device, manifest: asset.manifest)
  }
  init(renderer nativeRenderer: FKRenderer, device: MTLDevice, manifest: ModelAsset.Manifest) {
    self.nativeRenderer = nativeRenderer
    self.manifest = manifest
    self.device = device
    parameters = Dictionary(
      nativeRenderer.parameters.enumerated().map { ($1, $0) }, uniquingKeysWith: min)
    parts = Dictionary(nativeRenderer.parts.enumerated().map { ($1, $0) }, uniquingKeysWith: min)
  }
  func parameterIndex(_ id: String) -> Int? { parameters[id] }
  func blendMotion(_ id: String, index: Int?, _ value: Float, _ weight: Float) {
    if let index {
      nativeRenderer.blendMotion(index, value: value, weight: weight)
    } else if value.isFinite {
      let old = virtualParameters[id] ?? 0
      virtualParameters[id] = fmaf(value - old, weight, old)
    }
  }
  public subscript(parameter id: String) -> Float {
    get { parameters[id].map { nativeRenderer.parameter($0) } ?? virtualParameters[id] ?? 0 }
    set {
      if let i = parameters[id] {
        nativeRenderer.setParameter(i, value: newValue)
      } else if newValue.isFinite {
        virtualParameters[id] = newValue
      }
    }
  }
  public subscript(part id: String) -> Float {
    get { parts[id].map { nativeRenderer.part($0) } ?? 0 }
    set { if let i = parts[id] { nativeRenderer.setPart(i, opacity: newValue) } }
  }
  public func setGroup(_ name: String, value: Float) {
    for group in manifest.groups ?? [] where group.name == name {
      for id in group.ids {
        if group.target == "Part" { self[part: id] = value } else { self[parameter: id] = value }
      }
    }
  }
  public func hitTest(_ name: String, modelPoint: CGPoint) -> Bool {
    manifest.hitAreas?.contains { $0.name == name && nativeRenderer.hit($0.id, point: modelPoint) }
      ?? false
  }
  /// A synchronous readback barrier for tests and thumbnails. Use FacetMetalView for animation.
  public func snapshot(to texture: MTLTexture) throws {
    try FacetRenderer(model: self).snapshot(to: texture)
  }
  public static func load(from url: URL, device: MTLDevice? = MTLCreateSystemDefaultDevice())
    async throws -> FacetModel
  {
    let asset = try await ModelAsset.load(from: url)
    try Task.checkCancellation()
    let model = try FacetModel(asset: asset, device: device)
    model.applyLayout()
    return model
  }
}

/// Both functions must be thread-safe. Return distinct writable blocks aligned
/// as requested, valid until released, or nil on allocation failure.
public struct ModelAllocator: Sendable {
  public typealias Allocate = @convention(c) (Int, Int) -> UnsafeMutableRawPointer?
  public typealias Release = @convention(c) (UnsafeMutableRawPointer) -> Void
  let allocate: Allocate
  let release: Release
  public init(allocate: @escaping Allocate, release: @escaping Release) {
    self.allocate = allocate
    self.release = release
  }
}
extension FacetModel {
  public var usesOfflineShaders: Bool { nativeRenderer.usedOfflineShaders }
  public typealias CoreLogger = @convention(c) (UnsafePointer<CChar>) -> Void
  /// Process-wide Core hook. Save and restore the returned callback. Configure before creating models.
  public static func installCoreLogger(_ handler: CoreLogger?) -> CoreLogger? {
    FKRenderer.installLog(handler)
  }
}
