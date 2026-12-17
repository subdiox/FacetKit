import FacetKit
import Foundation
import Testing

private struct Scenario: Decodable {
  struct Frame: Decodable {
    let t: Double
    let angle, opacity: Float
    let ended: Bool
    let events: [String]
  }
  let name: String
  let mode: Int
  let fadeLoop: Bool
  let offset: Double
  let frames: [Frame]
}

@Test(.enabled(if: ProcessInfo.processInfo.environment["FK_MOTIONS"] != nil))
@MainActor func compareMotions() async throws {
  let env = ProcessInfo.processInfo.environment
  let folder = URL(fileURLWithPath: try #require(env["FK_MOTIONS"]))
  let resource = URL(fileURLWithPath: try #require(env["FK_RESOURCES"])).appending(
    path: "Hiyori/Hiyori.model3.json")
  let player = try await FacetAnimator.load(from: resource)
  player.scheduler.configure([.motion])
  player.model[parameter: "ParamAngleX"] = 2
  player.saveParameters()
  let cases = try JSONDecoder().decode(
    [Scenario].self, from: Data(contentsOf: folder.appending(path: "expected.json")))
  try #require(cases.count == 168)
  var total = 0
  var bad = 0
  var eventErrors = 0
  var finishErrors = 0
  var peak: Float = 0
  for item in cases {
    var motion = try Motion(
      data: Data(contentsOf: folder.appending(path: item.name + ".motion3.json")))
    motion.behavior = item.mode == 1 ? .legacy : .interpolatedLoop
    motion.loopFadeIn = item.fadeLoop
    player.stop(immediately: true)
    var events = [String]()
    player.onEvent = { events.append($0) }
    let id = player.start(motion, offset: item.offset)
    try #require(id != nil)
    var last = 0.0
    for frame in item.frames {
      events = []
      player.advance(by: frame.t - last)
      last = frame.t
      let value = player.model[parameter: "ParamAngleX"]
      let diff = max(abs(value - frame.angle), abs(player.model.opacity - frame.opacity))
      guard diff.isFinite else { throw ModelError.invalidMotion }
      peak = max(peak, diff)
      if diff > 0.00001 {
        bad += 1
        print("DIFF", item.name, frame.t, value, frame.angle, player.model.opacity, frame.opacity)
      }
      if events != frame.events {
        eventErrors += 1
        print("EVENT", item.name, frame.t, events, frame.events)
      }
      if frame.ended == player.isPlaying {
        finishErrors += 1
        print("END", item.name, frame.t)
      }
      total += 1
    }
  }
  print("MOTIONS", cases.count, total, bad, eventErrors, finishErrors, peak)
  #expect(bad == 0)
  #expect(eventErrors == 0)
  #expect(finishErrors == 0)
}

@Test(.enabled(if: ProcessInfo.processInfo.environment["FK_MOTIONS"] != nil))
@MainActor func compareMotionAssets() async throws {
  let env = ProcessInfo.processInfo.environment
  let folder = URL(fileURLWithPath: try #require(env["FK_MOTIONS"]))
  let base = URL(fileURLWithPath: try #require(env["FK_RESOURCES"]))
  let dirs = try FileManager.default.contentsOfDirectory(atPath: folder.path).filter {
    $0.hasSuffix(".model3.json")
  }.sorted()
  try #require(!dirs.isEmpty)
  var count = 0
  var frames = 0
  for dir in dirs {
    let name = String(dir.dropLast(".model3.json".count))
    let path =
      name == "kei_vowels_pro"
      ? URL(fileURLWithPath: try #require(env["FK_KEI"])) : base.appending(path: name + "/" + dir)
    let player = try await FacetAnimator.load(from: path)
    player.scheduler.configure([.motion])
    let model = player.model
    let ids = model.parameterIDs
    for id in ids { model[parameter: id] = model.limits(for: id).y }
    player.saveParameters()
    var index = 0
    for group in player.motions.keys.sorted() {
      for var clip in player.motions[group] ?? [] {
        let bytes = try Data(contentsOf: folder.appending(path: dir + "/\(index).bin"))
        let trace = bytes.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
        let width = ids.count + 1
        try #require(trace.count > 0 && trace.count % width == 0)
        var peak: Float = 0
        var detail = ""
        var bad = 0
        var previous = 0.0
        clip.loops = false
        player.stop(immediately: true)
        try #require(player.play(clip))
        for j in stride(from: 0, to: trace.count, by: width) {
          let t = Double(trace[j])
          player.advance(by: t - previous)
          previous = t
          frames += 1
          for (k, id) in ids.enumerated() {
            let actual = model[parameter: id]
            let target = trace[j + k + 1]
            let diff = abs(target - actual)
            guard diff.isFinite else { throw ModelError.invalidMotion }
            if diff > 0.00001 { bad += 1 }
            if diff > peak {
              peak = diff
              detail = "\(t) \(id) \(target) \(actual)"
            }
          }
        }
        print("ASSET", name, index, peak, bad, detail)
        #expect(peak <= 0.00001)
        count += 1
        index += 1
      }
    }
  }
  print("ASSETS", count, frames)
}

@Test(.enabled(if: ProcessInfo.processInfo.environment["FK_MOTIONS"] != nil))
@MainActor func compareMotionTransitions() async throws {
  let env = ProcessInfo.processInfo.environment
  let folder = URL(fileURLWithPath: try #require(env["FK_MOTIONS"]))
  let url = URL(fileURLWithPath: try #require(env["FK_RESOURCES"])).appending(
    path: "Hiyori/Hiyori.model3.json")
  func data(_ file: String) throws -> Data { try Data(contentsOf: folder.appending(path: file)) }
  let expected = try JSONDecoder().decode([[[Float]]].self, from: data("transitions.json"))
  try #require(expected.count == 16)
  let asset = try await ModelAsset.load(from: url)
  let model = try FacetModel(asset: asset)
  let id = "ParamAngleX"
  var facePeak: Float = 0
  var motionPeak: Float = 0
  for (pair, rows) in expected.enumerated() {
    let a = pair / 4
    let b = pair % 4
    let player = try FacetAnimator(model: model, asset: asset)
    model[parameter: id] = 2
    player.saveParameters()
    for (i, row) in rows.enumerated() {
      let change = [0, 5, 7].contains(i)
      if change {
        let face = i == 0 ? a : i == 5 ? b : (a + b) % 4
        let kind = i == 0 ? 0 : i == 5 ? 1 : 3
        player.express(
          try JSONDecoder().decode(Expression.self, from: data("face\(face).exp3.json")))
        let motion = try Motion(data: data("\(kind)-2-\(i==0 ? a:b)-0.motion3.json"))
        try #require(player.play(motion, force: true))
      }
      for (k, stage) in [UpdateScheduler.Stage.expression, .motion].enumerated() {
        player.scheduler.configure([stage])
        player.advance(by: change ? 0 : 0.0625)
        let diff = abs(model[parameter: id] - row[k])
        if k == 0 { facePeak = max(facePeak, diff) } else { motionPeak = max(motionPeak, diff) }
        if diff > 0.00001 { print("TRANS", pair, i, k, model[parameter: id], row[k]) }
      }
    }
  }
  print("TRANSITIONS", facePeak, motionPeak)
  #expect(facePeak < 0.00001 && motionPeak < 0.00001)
}
