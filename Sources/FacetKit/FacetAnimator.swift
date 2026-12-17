import Foundation

private func ease(_ time: Double, _ duration: Double) -> Float {
  if duration <= 0 { return 1 }
  let progress = Float(time) / Float(duration)
  if progress <= 0 { return 0 }
  if progress >= 1 { return 1 }
  return 0.5 - 0.5 * cosf(progress * Float(Double.pi))
}

/// Playback state belongs to one model. Apply external tracking after advance(by:).
@MainActor public final class FacetAnimator {
  public struct PlaybackState: Sendable {
    public let id: UUID
    public let priority: Int
    public let time: Double
    public let stopping, paused, loops: Bool
  }
  public var playbacks: [PlaybackState] {
    queue.map {
      PlaybackState(
        id: $0.id, priority: $0.priority, time: $0.time, stopping: $0.stopped != nil,
        paused: $0.paused, loops: $0.motion.loops)
    }
  }
  public var reservedPriority: Int { reserved }
  public var expressionWeights: [Float] { faces.map(\.weight) }
  public var blinkIDs: [String]
  public var lipSyncIDs: [String]
  public var acceleration = SIMD3<Float>.zero
  public var accelerationBindings = [String: SIMD3<Float>]()
  public var randomizeBlink = false
  private var nextBlink: Double?
  private struct Playback {
    let id: UUID
    var paused = false
    var origin: Float = 0
    var fadeOrigin: Float = 0
    var elapsed = 0.0
    var completion: (@MainActor (UUID) -> Void)?
    let indices: [Int?]
    var motion: Motion
    var priority: Int
    var time: Double = 0
    var stopped: Double?
  }
  private struct Face {
    var weight: Float = 0
    let expression: Expression
    var time: Double = 0
    var stopped: Double?
  }
  public let model: FacetModel
  public private(set) var motions = [String: [Motion]]()
  public private(set) var expressions = [String: Expression]()
  /// Safety limit for pathological time jumps. Set to suit the host's event budget.
  public var eventLimitPerUpdate = 65536
  public private(set) var eventsTruncated = false
  public var onEvent: (@MainActor (String) -> Void)?
  public var onFinished: (@MainActor () -> Void)?
  public var breath = [Breath]()
  public let scheduler = UpdateScheduler()
  public var look = [Look("ParamEyeBallX", x: 1), Look("ParamEyeBallY", y: 1)]
  public var blinkProfile = Blink()
  public var automaticBlink = false
  public var lipSync: Float?
  public var gaze = CGPoint.zero
  public var physics: PhysicsRig?
  public private(set) var time = 0.0
  private var queue = [Playback]()
  private var faces = [Face]()
  private var pose: Pose?
  private var saved = Data()
  private var base = [String: Float]()
  public private(set) var tracker = GazeTracker()
  private var reserved = 0
  public var isPlaying: Bool { !queue.isEmpty }
  public init(model: FacetModel) {
    self.model = model
    blinkIDs = model.manifest.groups?.filter { $0.name == "EyeBlink" }.flatMap(\.ids) ?? []
    lipSyncIDs = model.manifest.groups?.filter { $0.name == "LipSync" }.flatMap(\.ids) ?? []
    saveParameters()
  }
  public convenience init(model: FacetModel, asset: ModelAsset) throws {
    self.init(model: model)
    let refs = asset.manifest.references
    for (name, files) in refs.motions ?? [:] {
      motions[name] = try files.map { file in
        guard let data = asset.files[file.file] else { throw ModelError.invalidPath(file.file) }
        var motion = try Motion(data: data)
        if let t = file.fadeInTime, t >= 0 { motion.fadeIn = t }
        if let t = file.fadeOutTime, t >= 0 { motion.fadeOut = t }
        return motion
      }
    }
    for item in refs.expressions ?? [] {
      if let data = asset.files[item.file] {
        expressions[item.name ?? item.file] = try JSONDecoder().decode(Expression.self, from: data)
      }
    }
    if let path = refs.pose, let data = asset.files[path] {
      pose = try JSONDecoder().decode(Pose.self, from: data)
    }
    if let path = refs.physics, let data = asset.files[path] {
      physics = try PhysicsRig(data: data)
    }
    resetPose()
    saveParameters()
  }
  public func resetPose() {
    for group in pose?.groups ?? [] {
      for (i, part) in group.enumerated() {
        model[part: part.id] = i == 0 ? 1 : 0
        model[parameter: part.id] = i == 0 ? 1 : 0
        base[part.id] = model[parameter: part.id]
        for link in part.link ?? [] { model[part: link] = model[part: part.id] }
      }
    }
  }
  public func saveParameters() {
    saved = model.nativeRenderer.parameterSnapshot()
    for group in pose?.groups ?? [] {
      for part in group { base[part.id] = model[parameter: part.id] }
    }
  }
  public func restoreParameters() {
    model.nativeRenderer.restoreSnapshot(saved)
    for (id, v) in base { model[parameter: id] = v }
  }
  public func reserve(priority: Int) -> Bool {
    guard priority > reserved, priority > (queue.last?.priority ?? 0) else { return false }
    reserved = priority
    return true
  }
  @discardableResult public func play(
    _ group: String, index: Int = 0, priority: Int = 1, loop: Bool? = nil, force: Bool = false
  ) -> Bool {
    guard let list = motions[group], list.indices.contains(index) else { return false }
    var clip = list[index]
    if let loop { clip.loops = loop }
    return play(clip, priority: priority, force: force)
  }
  @discardableResult public func play(_ motion: Motion, priority: Int = 1, force: Bool = false)
    -> Bool
  {
    start(motion, priority: priority, force: force) != nil
  }
  @discardableResult public func start(
    _ motion: Motion, priority: Int = 1, force: Bool = false, offset: Double = 0,
    onStart: (@MainActor (UUID) -> Void)? = nil, onEnd: (@MainActor (UUID) -> Void)? = nil
  ) -> UUID? {
    guard Float(offset).isFinite, offset >= 0, motion.loops || offset <= motion.duration,
      force || (priority >= reserved && priority > (queue.last?.priority ?? 0))
    else { return nil }
    stop()
    let id = UUID()
    queue.append(
      Playback(
        id: id, origin: -Float(offset), completion: onEnd,
        indices: motion.tracks.map { model.parameterIndex($0.id) }, motion: motion,
        priority: priority,
        time: offset))
    onStart?(id)
    return id
  }
  @discardableResult public func seek(_ id: UUID, to seconds: Double) -> Bool {
    guard Float(seconds).isFinite, seconds >= 0, let i = queue.firstIndex(where: { $0.id == id }),
      queue[i].stopped == nil
    else { return false }
    queue[i].time = queue[i].motion.loops ? seconds : min(seconds, queue[i].motion.duration)
    queue[i].origin = Float(queue[i].elapsed) - Float(queue[i].time)
    return true
  }
  public func pause(_ id: UUID, _ paused: Bool = true) {
    if let i = queue.firstIndex(where: { $0.id == id && $0.stopped == nil }) {
      queue[i].paused = paused
    }
  }
  public func stop(_ id: UUID, immediately: Bool = false) {
    guard let i = queue.firstIndex(where: { $0.id == id }) else { return }
    if immediately {
      let v = queue.remove(at: i)
      v.completion?(id)
      return
    }
    queue[i].paused = false
    if queue[i].stopped == nil {
      queue[i].stopped = queue[i].time
      queue[i].priority = 0
    }
  }
  public func stop(immediately: Bool = false) {
    reserved = 0
    if immediately {
      let old = queue
      queue.removeAll()
      for v in old { v.completion?(v.id) }
      return
    }
    for i in queue.indices where queue[i].stopped == nil {
      queue[i].paused = false
      queue[i].stopped = queue[i].time
      queue[i].priority = 0
    }
  }
  public func express(_ expression: Expression) {
    express(nil)
    faces.append(Face(expression: expression))
  }
  public func express(_ name: String?) {
    for i in faces.indices where faces[i].stopped == nil { faces[i].stopped = faces[i].time }
    if let name, let expression = expressions[name] { faces.append(Face(expression: expression)) }
  }
  private var faceValues = [String: SIMD3<Float>]()
  private func updateExpressions(_ delta: Double) {
    guard !faces.isEmpty else { return }
    faceValues.removeAll(keepingCapacity: true)
    var total: Float = 0
    let clearing = faces.last?.stopped != nil
    for i in faces.indices {
      faces[i].time += delta
      let face = faces[i]
      let exp = face.expression
      let fin = ease(face.time, exp.fadeInTime ?? 1)
      let fout = face.stopped.map { 1 - ease(face.time - $0, exp.fadeOutTime ?? 1) } ?? 1
      let weight = fin * fout
      total += clearing ? weight : fin
      faces[i].weight = weight
      for p in exp.parameters where faceValues[p.id] == nil {
        faceValues[p.id] = SIMD3(0, 1, model[parameter: p.id])
      }
      for id in faceValues.keys {
        let base = model[parameter: id]
        var incoming = SIMD3<Float>(0, 1, base)
        if let p = exp.parameters.first(where: { $0.id == id }) {
          switch p.blend {
          case "Overwrite": incoming.z = p.value
          case "Multiply": incoming.y = p.value
          default: incoming.x = p.value
          }
        }
        if i == 0 {
          faceValues[id] = incoming
        } else if var previous = faceValues[id] {
          previous.z = base
          faceValues[id] = (incoming * weight).addingProduct(
            previous, SIMD3<Float>(repeating: 1 - weight))
        }
      }
    }
    let weight = min(1, total)
    for (id, v) in faceValues {
      let old = model[parameter: id]
      model[parameter: id] = (v.z + v.x) * v.y
      model[parameter: id] = fmaf(old, 1 - weight, model[parameter: id] * weight)
    }
    if clearing {
      faces.removeAll { face in
        face.stopped.map { face.time - $0 >= (face.expression.fadeOutTime ?? 1) } ?? false
      }
    } else if faces.count > 1, faces.last?.weight == 1 {
      faces.removeFirst(faces.count - 1)
    }
  }
  public func advance(by delta: Double) {
    guard Float(delta).isFinite, delta >= 0, (time + delta).isFinite else { return }
    time += delta
    restoreParameters()
    eventsTruncated = false
    var events = [(offset: Double, value: String)]()
    var finished = [Playback]()
    let wasPlaying = isPlaying
    for stage in scheduler.stages {
      switch stage {
      case .motion:
        scheduler.run(.beforeMotion, model, delta)

        for i in queue.indices {
          let old = queue[i].time
          let step = queue[i].paused ? 0 : delta
          queue[i].time += step
          queue[i].elapsed += step
          let v = queue[i]
          let clip = v.motion
          let now = Float(v.elapsed)
          let before = Float(v.elapsed - step)
          let period = Float(clip.period)
          var local = max(0, now - v.origin)
          if clip.loops && local >= period {
            // Native samples the endpoint before resetting either clock.
            if local > period {
              if local / period < 1024 {
                while local > period { local -= period }
              } else {
                local = local.truncatingRemainder(dividingBy: period)
                if local == 0 { local = period }
              }
            }
            queue[i].origin = clip.behavior == .legacy ? now : now - local
            if clip.loopFadeIn { queue[i].fadeOrigin = queue[i].origin }
          }
          let t = Double(local)
          let remaining = min(
            clip.loops ? .infinity : Double((v.origin + Float(clip.duration)) - now),
            v.stopped.map { $0 + clip.fadeOut - v.time } ?? .infinity)
          if clip.fps > 0 {
            // The queue checks events against the updated loop origin.
            let lower = before - queue[i].origin
            let upper = now - queue[i].origin
            for event in clip.events where Float(event.time) > lower && Float(event.time) <= upper {
              guard events.count < eventLimitPerUpdate else {
                eventsTruncated = true
                break
              }
              events.append((Double(Float(event.time) - lower), event.value))
            }
          } else {
            for event in clip.events {
              var when = event.time
              if clip.loops && when <= old && !(old == 0 && when == 0) {
                when += (floor((old - when) / clip.period) + 1) * clip.period
              }
              while true {
                if when > v.time || when > (v.stopped.map { $0 + clip.fadeOut } ?? .infinity) {
                  break
                }
                if when > old || (old == 0 && step > 0 && event.time == 0) {
                  guard events.count < eventLimitPerUpdate else {
                    eventsTruncated = true
                    break
                  }
                  events.append((when - old, event.value))
                }
                if !clip.loops || when + clip.period <= when { break }
                when += clip.period
              }
            }
          }
          let elapsed = Double(now - v.fadeOrigin)
          let fade = ease(elapsed, clip.fadeIn) * ease(remaining, clip.fadeOut)
          var blink: Float?
          var lip: Float?
          for track in clip.tracks where track.target == "Model" {
            let value = clip.sample(track, at: t)
            switch track.id {
            case "EyeBlink": blink = value
            case "LipSync": lip = value
            case "Opacity": model.opacity = value
            default: break
            }
          }
          for (index, track) in clip.tracks.enumerated() where track.target != "Model" {
            let input = track.fadeIn.flatMap { $0 >= 0 ? $0 : nil } ?? clip.fadeIn
            let output = track.fadeOut.flatMap { $0 >= 0 ? $0 : nil } ?? clip.fadeOut
            let weight =
              input == clip.fadeIn && output == clip.fadeOut
              ? fade : ease(elapsed, input) * ease(remaining, output)
            var value = clip.sample(track, at: t)
            if track.target == "PartOpacity" {
              model[parameter: track.id] = value
              // Pose resolves the virtual parameter to linked part opacities.
            } else if track.target == "Parameter" {
              if let blink, blinkIDs.contains(track.id) { value *= blink }
              if let lip, lipSyncIDs.contains(track.id) { value += lip }
              model.blendMotion(track.id, index: v.indices[index], value, weight)
            }
          }
          func overlay(_ ids: [String], _ value: Float) {
            for id in ids
            where !clip.tracks.contains(where: { $0.id == id && $0.target == "Parameter" }) {
              let current = model[parameter: id]
              model[parameter: id] = fmaf(value - current, fade, current)
            }
          }
          if let blink { overlay(blinkIDs, blink) }
          if let lip { overlay(lipSyncIDs, lip) }
        }
        queue.removeAll { v in
          let ended =
            (!v.motion.loops && Float(v.elapsed) - v.origin >= Float(v.motion.duration))
            || (v.stopped.map { v.time - $0 > v.motion.fadeOut } ?? false)
          if ended { finished.append(v) }
          return ended
        }
        scheduler.run(.afterMotion, model, delta)
      case .blink:
        var blink: Float = 1
        if automaticBlink {
          if randomizeBlink {
            let length =
              max(0, blinkProfile.closing) + max(0, blinkProfile.closed)
              + max(0, blinkProfile.opening)
            if nextBlink == nil || time >= (nextBlink ?? 0) + length {
              nextBlink = time + Double.random(in: 0...max(0, 2 * blinkProfile.interval - 1))
            }
            if let start = nextBlink, time >= start {
              blink = blinkProfile.openness(
                at: time - start + max(0, blinkProfile.interval - length))
            }
          } else {
            blink = blinkProfile.openness(at: time)
          }
        }
        if blink != 1 { for id in blinkIDs { model[parameter: id] *= blink } }
      case .expression:
        updateExpressions(delta)
        scheduler.run(.afterExpression, model, delta)
      case .breath:
        for b in breath where b.period > 0 {
          model[parameter: b.id] +=
            (b.offset + b.amplitude * sin(Float(time) * 2 * Float.pi / b.period)) * b.weight
        }
      case .look:
        tracker.update(toward: SIMD2(Float(gaze.x), Float(gaze.y)), delta: Float(delta))
        let tracking = tracker.position
        for (id, factor) in accelerationBindings {
          model[parameter: id] += (acceleration * factor).sum()
        }
        for binding in look {
          model[parameter: binding.id] +=
            tracking.x * binding.x + tracking.y * binding.y + tracking.x * tracking.y * binding.xy
        }
      case .physics:
        scheduler.run(.beforePhysics, model, delta)
        physics?.advance(model, by: delta)
        scheduler.run(.afterPhysics, model, delta)
      case .pose:
        pose?.apply(model, delta: delta)
      case .lipSync:
        if let lipSync { for id in lipSyncIDs { model[parameter: id] = lipSync } }
      }
    }
    scheduler.run(.final, model, delta)
    for event in events.sorted(by: { $0.offset < $1.offset }) { onEvent?(event.value) }
    for v in finished { v.completion?(v.id) }
    if wasPlaying && !isPlaying { onFinished?() }
  }
}
