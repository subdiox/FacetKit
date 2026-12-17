import FacetKit
import Foundation
import MetalKit
import SwiftUI
import Testing

func clip(_ segments: String) throws -> Motion {
  let json = """
    {"Version":3,"Meta":{"Duration":1,"Loop":false},"Curves":[{"Target":"Parameter","Id":"ParamAngleX","Segments":[\(segments)]}]}
    """
  return try Motion(data: Data(json.utf8))
}
@Test func curves() throws {
  #expect(try clip("0,0,0,1,2").tracks[0].value(at: 0.5) == 1)
  #expect(try clip("0,0,2,1,2").tracks[0].value(at: 0.5) == 0)
  #expect(try clip("0,0,3,1,2").tracks[0].value(at: 0.5) == 2)
  let curve = try clip("0,0,1,0,0,1,1,1,1").tracks[0]
  #expect(abs(curve.value(at: 0.5) - 0.5) < 0.0001)
  #expect(curve.value(at: 1) == 1)
  #expect(throws: ModelError.self) { try clip("0,0,1,0") }
  #expect(throws: ModelError.self) { try clip("0,0,0,-1,1") }
}
@Test func pathTraversal() throws {
  let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
  try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
  defer { try? FileManager.default.removeItem(at: root) }
  let url = root.appending(path: "model.json")
  try Data(#"{"FileReferences":{"Moc":"../outside","Textures":[]}}"#.utf8).write(to: url)
  #expect(throws: ModelError.self) { try ModelAsset(contentsOf: url) }
}
@Test(.enabled(if: ProcessInfo.processInfo.environment["FK_RESOURCES"] != nil))
@MainActor func integration() async throws {
  let env = ProcessInfo.processInfo.environment
  let root = URL(fileURLWithPath: try #require(env["FK_RESOURCES"]))
  let device = try #require(MTLCreateSystemDefaultDevice())
  let d = MTLTextureDescriptor.texture2DDescriptor(
    pixelFormat: .bgra8Unorm, width: 320, height: 320, mipmapped: false)
  d.storageMode = .shared
  d.usage = .renderTarget
  let target = try #require(device.makeTexture(descriptor: d))
  var paths = ["Hiyori", "Haru", "Mao", "Rice", "Mark", "Wanko", "Natori", "Ren"].map {
    root.appending(path: "\($0)/\($0).model3.json")
  }
  if let kei = env["FK_KEI"] { paths.append(URL(fileURLWithPath: kei)) }
  for path in paths {
    print("Testing", path.lastPathComponent)
    let asset = try await ModelAsset.load(from: path)
    let model = try FacetModel(asset: asset, device: device)
    _ = try asset.displayInfo()
    _ = try asset.userData()
    if env["FK_REQUIRE_OFFLINE"] != nil { #expect(model.usesOfflineShaders) }
    let animator = try FacetAnimator(model: model, asset: asset)
    let renderer = FacetRenderer(model: model)
    #expect(renderer.model === animator.model)
    let bytes = try #require(asset.files[asset.manifest.references.moc])
    let version = try #require(FacetModel.mocVersion(of: bytes))
    #expect(version <= FacetModel.latestMocVersion)
    #expect(FacetModel.mocVersion(of: Data()) == nil)
    let mesh = try #require(model.drawable(model.drawableIDs[0]))
    #expect(mesh.positions.count == mesh.uv.count)
    #expect(mesh.indices.allSatisfy { Int($0) < mesh.positions.count })
    let image = try #require(model.texture(at: mesh.textureIndex))
    #expect(model.bind(image, at: mesh.textureIndex))
    #expect(!model.bind(image, at: -1))
    if model.offscreenCount > 0 {
      let layer = try #require(model.offscreen(at: 0))
      let owner = try #require(layer.owner)
      #expect(model.offscreenIndex(of: owner) == 0)
      model.style(MeshStyle(cullBackFaces: true), offscreen: 0)
    }
    model.viewport = CGRect(x: 32, y: 32, width: 256, height: 256)
    model.tint = SIMD3(1, 0.5, 1)
    for high in [false, true] {
      try model.configureMaskAtlas(side: 512, columns: 4, highPrecision: high)
      try model.snapshot(to: target)
      let atlas = try #require(model.maskAtlas)
      #expect(atlas.pixelFormat == (high ? .r16Float : .r8Unorm))
      if path.lastPathComponent == "Hiyori.model3.json" {
        let row = 512 * (high ? 2 : 1)
        var pixels = [UInt8](repeating: 0, count: 512 * row)
        atlas.getBytes(
          &pixels, bytesPerRow: row, from: MTLRegionMake2D(0, 0, 512, 512), mipmapLevel: 0)
        #expect(pixels.contains { $0 != 0 })
        #expect(model.drawableIDs.contains { model.maskCell(drawable: $0) != nil })
      }
    }
    model.releaseRenderTargets()
    #expect(model.maskAtlas == nil)
    try model.configureMaskAtlas(side: 0)
    model.viewport = nil
    model.tint = .one
    try renderer.snapshot(to: target)
    let invalid = MTLTextureDescriptor.texture2DDescriptor(
      pixelFormat: .rgba8Unorm, width: 8, height: 8, mipmapped: false)
    invalid.usage = .renderTarget
    let incompatible = try #require(device.makeTexture(descriptor: invalid))
    #expect(renderer.render(to: incompatible) == nil)
    if path.lastPathComponent == "Hiyori.model3.json" {
      let custom = ModelAllocator(
        allocate: { size, alignment in
          UnsafeMutableRawPointer.allocate(byteCount: size, alignment: alignment)
        }, release: { $0.deallocate() })
      let allocated = try FacetModel(asset: asset, allocator: custom)
      try allocated.snapshot(to: target)
      let rebuilt = try ModelAsset(manifestData: asset.manifestData) {
        try #require(asset.files[$0])
      }
      let clone = try model.recreated(using: rebuilt, on: device)
      clone.pan(by: CGPoint(x: 9, y: -9), zoom: 2)
      #expect(clone.offset == CGPoint(x: 1, y: -1))
      try clone.snapshot(to: target)
      let loaded = try await FacetModel.load(from: path)
      #expect(loaded.drawableIDs == model.drawableIDs)
      _ = FacetView(model: loaded)
      let player = try await FacetAnimator.load(from: path)
      _ = FacetView(animator: player)
      #expect(FacetMetalView(animator: player).renderer.model === player.model)
    }
    model.projection = matrix_identity_float4x4
    #expect(
      model.modelPoint(CGPoint(x: 240, y: 80), in: CGSize(width: 320, height: 320))
        == CGPoint(x: 0.5, y: 0.5))
    model.projection = nil
    model.anisotropy = 32
    #expect(model.anisotropy == 16)
    model.anisotropy = 1
    let id = try #require(model.parameterIDs.first)
    let range = model.limits(for: id)
    model.setRepeat(id, enabled: false)
    model[parameter: id] = range.z + 100
    #expect(model[parameter: id] == range.z)
    if range.z > range.x {
      model.setRepeat(id, enabled: true)
      model[parameter: id] = range.z + (range.z - range.x) / 2
      #expect(abs(model[parameter: id] - (range.x + range.z) / 2) < 0.001)
    }
    model.setRepeat(id, enabled: nil)
    #expect(!model.keys(for: id).isEmpty)
    #expect(
      model.modelPoint(CGPoint(x: 160, y: 160), in: CGSize(width: 320, height: 320)) == .zero)
    _ = try asset.userData()
    _ = try asset.displayInfo()
    if path.lastPathComponent == "Ren.model3.json" { #expect(model.offscreenCount == 24) }
    var order = [Int]()
    let token = animator.scheduler.add(.final, priority: 10) { _, _ in order.append(2) }
    animator.scheduler.add(.final, priority: 0) { _, _ in order.append(1) }
    animator.advance(by: 0)
    #expect(order == [1, 2])
    animator.scheduler.remove(token)
    animator.scheduler.removeAll()
    let view = FacetMetalView(model: model)
    #expect(view.model === model)
    _ = FacetView(model: model)
    let first = try #require(animator.motions.keys.sorted().first)
    #expect(animator.play(first, loop: true))
    #expect(!animator.play(first))
    animator.express(animator.expressions.keys.sorted().first)
    animator.automaticBlink = true
    animator.lipSync = 0.7
    animator.gaze = CGPoint(x: 0.2, y: -0.1)
    var original = [UInt32]()
    for frame in 0..<60 {
      animator.advance(by: 1 / 60)
      if frame % 10 == 0 || frame == 59 {
        try model.snapshot(to: target)
        var pixels = [UInt32](repeating: 0, count: 320 * 320)
        pixels.withUnsafeMutableBytes { ptr in
          target.getBytes(
            ptr.baseAddress!, bytesPerRow: 320 * 4, from: MTLRegionMake2D(0, 0, 320, 320),
            mipmapLevel: 0)
        }
        #expect(pixels.contains { $0 != 0 })
        if frame == 0 { original = pixels }
        if frame == 59 { #expect(original != pixels) }
      }
    }
    animator.stop(immediately: true)
    var events = [String]()
    animator.onEvent = { events.append($0) }
    let json =
      #"{"Version":3,"Meta":{"Duration":1,"Loop":true},"Curves":[],"UserData":[{"Time":0.25,"Value":"a"},{"Time":0.75,"Value":"b"}]}"#
    let eventsClip = try Motion(data: Data(json.utf8))
    #expect(animator.play(eventsClip))
    animator.advance(by: 2.1)
    #expect(events == ["a", "b", "a", "b"])
    animator.stop(immediately: true)
    var started: UUID?
    var ended: UUID?
    let entry = animator.start(
      eventsClip, offset: 0.1, onStart: { started = $0 }, onEnd: { ended = $0 })
    let handle = try #require(entry)
    #expect(started == handle)
    animator.pause(handle)
    animator.advance(by: 1)
    #expect(animator.playbacks.first?.time == 0.1)
    #expect(animator.seek(handle, to: 0.7))
    animator.pause(handle, false)
    events = []
    animator.advance(by: 0.1)
    #expect(events == ["b"])
    events.removeAll()
    animator.advance(by: 150)
    #expect(events.count == 300)
    #expect(!animator.eventsTruncated)
    animator.eventLimitPerUpdate = 5
    animator.advance(by: 10000)
    #expect(animator.eventsTruncated)
    animator.stop(handle, immediately: true)
    #expect(ended == handle)
    animator.scheduler.configure([.lipSync, .physics, .lipSync])
    #expect(animator.scheduler.stages == [.lipSync, .physics])
    animator.resetPose()
    let rig = try #require(animator.physics)
    rig.stabilize(model)
    #expect(rig.strand(at: 0) != nil)
    #expect(rig.strand(at: rig.chainCount) == nil)
    #expect(model.parameterIDs.allSatisfy { model[parameter: $0].isFinite })
  }
}

@Test func blinkTiming() {
  let b = Blink(interval: 2, closing: 0.25, closed: 0.25, opening: 0.5)
  #expect(b.openness(at: 0.5) == 1)
  #expect(b.openness(at: 1.125) == 0.5)
  #expect(b.openness(at: 1.4) == 0)
  #expect(b.openness(at: 1.75) == 0.5)
  #expect(b.openness(at: 2) == 1)
}
@Test func cancelledLoading() async {
  let task = Task {
    withUnsafeCurrentTask { $0?.cancel() }
    return try await ModelAsset.load(from: URL(fileURLWithPath: "/nonexistent/model.json"))
  }
  await #expect(throws: CancellationError.self) { try await task.value }
}

@Test func metadataValidation() throws {
  let invalid = #"{"Version":3,"Meta":{"Duration":1,"Loop":false,"TotalPointCount":4},"Curves":[]}"#
  #expect(throws: ModelError.self) { try Motion(data: Data(invalid.utf8)) }
  var m = try clip("0,0,0,1,2")
  m.setFade(for: StandardID.paramAngleX, fadeIn: 0.1, fadeOut: 0.2)
  #expect(m.tracks[0].fadeIn == 0.1)
  let cdi = try JSONDecoder().decode(
    DisplayInfo.self, from: Data(#"{"CombinedParameters":[["x","y"]]}"#.utf8))
  #expect(cdi.combinedParameters == [["x", "y"]])
}
