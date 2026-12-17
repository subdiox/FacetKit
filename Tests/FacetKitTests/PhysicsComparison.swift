import FacetKit
import Foundation
import Testing

@Test(.enabled(if: ProcessInfo.processInfo.environment["FK_TRACES"] != nil))
@MainActor func comparePhysics() async throws {
  let env = ProcessInfo.processInfo.environment
  let base = URL(fileURLWithPath: try #require(env["FK_RESOURCES"]))
  let dir = URL(fileURLWithPath: try #require(env["FK_TRACES"]))
  let names = try FileManager.default.contentsOfDirectory(atPath: dir.path).filter {
    $0.hasSuffix(".model3.json.bin")
  }.sorted()
  #expect(!names.isEmpty)
  for file in names {
    let cold = file.hasPrefix("cold-")
    let id = String(file.dropFirst(cold ? 5 : 0).dropLast(".model3.json.bin".count))
    let url: URL
    if id == "Variant" {
      url = base.appending(path: "Hiyori/Hiyori.model3.json")
    } else if id == "kei_vowels_pro" {
      url = URL(fileURLWithPath: try #require(env["FK_KEI"]))
    } else {
      url = base.appending(path: "\(id)/\(id).model3.json")
    }
    let player = try await FacetAnimator.load(from: url)
    let rig: PhysicsRig
    if id == "Variant" {
      rig = try PhysicsRig(
        data: Data(contentsOf: dir.appending(path: "Variant/variant.physics3.json")))
    } else {
      rig = try #require(player.physics)
    }
    if cold {
      rig.wind = SIMD2(0.08, -0.03)
      rig.gravity.x = 0.13
    }
    let model = player.model
    let ids = model.parameterIDs
    let data = try Data(contentsOf: dir.appending(path: file))
    let trace = data.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
    let stride = 1 + ids.count * 2
    try #require(trace.count == 361 * stride)
    var peak: Float = 0
    var worst = ""
    var total = 0.0
    var errors = 0
    for frame in 0...360 {
      let start = frame * stride
      for (i, name) in ids.enumerated() { model[parameter: name] = trace[start + 1 + i] }
      if frame == 0 && !cold {
        rig.stabilize(model)
      } else {
        rig.advance(model, by: Double(trace[start]))
      }
      for (i, name) in ids.enumerated() {
        let expected = trace[start + 1 + ids.count + i]
        let actual = model[parameter: name]
        let diff = abs(expected - actual)
        total += Double(diff)
        if !diff.isFinite { throw ModelError.invalidPhysics }
        if diff > 0 { errors += 1 }
        if diff > peak {
          peak = diff
          worst = "\(frame):\(name) ref=\(expected) actual=\(actual)"
        }
      }
    }
    print("TRACE", file, peak, errors, total / Double(361 * ids.count), worst)
    #expect(peak == 0)
  }
}
