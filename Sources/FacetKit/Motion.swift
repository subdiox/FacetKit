import Foundation

public struct Motion: Sendable {
  public struct Event: Decodable, Sendable {
    public let time: Double
    public let value: String

    private enum CodingKeys: String, CodingKey {
      case time = "Time"
      case value = "Value"
    }
  }
  private struct File: Decodable {
    struct Metadata: Decodable {
      let fps, fadeInTime, fadeOutTime: Double?
      let curves, segments, points, events, bytes: Int?
      let duration: Double
      let loop: Bool
      let areBeziersRestricted: Bool?

      private enum CodingKeys: String, CodingKey {
        case fadeInTime = "FadeInTime"
        case fadeOutTime = "FadeOutTime"
        case fps = "Fps"
        case curves = "CurveCount"
        case segments = "TotalSegmentCount"
        case points = "TotalPointCount"
        case events = "UserDataCount"
        case bytes = "TotalUserDataSize"
        case duration = "Duration"
        case loop = "Loop"
        case areBeziersRestricted = "AreBeziersRestricted"
      }
    }
    struct Curve: Decodable {
      let target, id: String
      let segments: [Double]
      let fadeInTime, fadeOutTime: Double?

      private enum CodingKeys: String, CodingKey {
        case target = "Target"
        case id = "Id"
        case segments = "Segments"
        case fadeInTime = "FadeInTime"
        case fadeOutTime = "FadeOutTime"
      }
    }
    let version: Int
    let meta: Metadata
    let curves: [Curve]
    let entries: [Event]?

    private enum CodingKeys: String, CodingKey {
      case version = "Version"
      case meta = "Meta"
      case curves = "Curves"
      case entries = "UserData"
    }
  }
  public struct Track: Sendable {
    public let target, id: String
    public fileprivate(set) var fadeIn, fadeOut: Double?
    fileprivate let points: [Double]
    fileprivate let ends: [Int]
    private let restricted: Bool
    fileprivate init(
      _ values: [Double], id: String, target: String, fadeIn: Double?, fadeOut: Double?,
      restricted: Bool
    ) throws {
      guard values.count >= 2, values.allSatisfy({ abs($0) < 1e10 }) else {
        throw ModelError.invalidMotion
      }
      self.id = id
      self.target = target
      self.fadeIn = fadeIn
      self.fadeOut = fadeOut
      self.restricted = restricted
      points = values.map { Double(Float($0)) }
      var offsets = [Int]()
      var i = 2
      while i < values.count {
        guard [0, 1, 2, 3].contains(values[i]) else { throw ModelError.invalidMotion }
        let end = i + (values[i] == 1 ? 5 : 1)
        guard end + 1 < values.count, values[end] >= values[i - 2] else {
          throw ModelError.invalidMotion
        }
        offsets.append(end)
        i = end + 2
      }
      ends = offsets
    }
    // Match the root selection of the native curve evaluator. On almost
    // vertical tangents two roots can lie within 0.01 of the unit interval.
    private func bezierTime(_ start: Int, _ time: Float) -> Float {
      let x0 = Float(points[start])
      let x1 = Float(points[start + 3])
      let x2 = Float(points[start + 5])
      let x3 = Float(points[start + 7])
      let a = fmaf(3, x1, fmaf(-3, x2, x3)) - x0
      let b = fmaf(3, x0, fmaf(3, x2, -6 * x1))
      let c = fmaf(3, x1, -3 * x0)
      let d = x0 - time
      func clipped(_ v: Float) -> Float { min(1, max(0, v)) }
      func accepted(_ v: Float) -> Bool { abs(v - 0.5) < 0.51 }
      if abs(a) < 0.00001 {
        if abs(b) < 0.00001 { return clipped(abs(c) < 0.00001 ? -d : -d / c) }
        return clipped(-(c + sqrtf(max(0, fmaf(c, c, -4 * b * d)))) / (2 * b))
      }
      let u = b / a
      let v = c / a
      let w = d / a
      let shift = u / 3
      let p = fmaf(3, v, -u * u) / 3 / 3
      let q = fmaf(27, w, fmaf(2 * u * u, u, -9 * u * v)) / 27 / 2
      let det = fmaf(q, q, p * p * p)
      if det < 0 {
        let radius = sqrtf(-p * p * p)
        let phase = acosf(min(1, max(-1, -q / radius)))
        let scale = 2 * cbrtf(radius)
        for k in 0...2 {
          let root = fmaf(scale, cosf((phase + Float(k * 2) * Float(Double.pi)) / 3), -shift)
          if k == 2 || accepted(root) { return clipped(root) }
        }
      }
      if det == 0 {
        let r = cbrtf(-q)
        let root = 2 * r - shift
        return clipped(accepted(root) ? root : -r - shift)
      }
      let sq = sqrtf(det)
      return clipped(cbrtf(sq - q) - cbrtf(sq + q) - shift)
    }
    public func value(at time: Double) -> Float {
      let time = Double(Float(time))
      var l = 0
      var r = ends.count
      while l < r {
        let mid = (l + r) / 2
        if points[ends[mid]] <= time { l = mid + 1 } else { r = mid }
      }
      guard l < ends.count else { return Float(points[points.count - 1]) }
      let start = l == 0 ? 0 : ends[l - 1]
      let end = ends[l]
      let a = Float(points[start + 1])
      let b = Float(points[end + 1])
      let x = Float(points[start])
      var t = max(0, (Float(time) - x) / (Float(points[end]) - x))
      func mix(_ from: Float, _ to: Float) -> Float { fmaf(to - from, t, from) }
      switch points[start + 2] {
      case 2: return a
      case 3: return b
      case 1:
        if !restricted { t = bezierTime(start, Float(time)) }
        let p = Float(points[start + 4])
        let q = Float(points[start + 6])
        let middle = mix(p, q)
        return mix(mix(mix(a, p), middle), mix(middle, mix(q, b)))
      default: return mix(a, b)
      }
    }
  }
  public let duration: Double
  public var loops: Bool
  public var fadeIn, fadeOut: Double
  public let events: [Event]
  public private(set) var tracks: [Track]
  public enum Behavior: Sendable { case legacy, interpolatedLoop }
  public var behavior: Behavior = .interpolatedLoop
  public var loopFadeIn = true
  public let fps: Double
  public var period: Double {
    Double(
      Float(duration) + (loops && behavior == .interpolatedLoop && fps > 0 ? 1 / Float(fps) : 0))
  }
  public mutating func setFade(for parameter: String, fadeIn: Double?, fadeOut: Double?) {
    for i in tracks.indices where tracks[i].target == "Parameter" && tracks[i].id == parameter {
      tracks[i].fadeIn = fadeIn
      tracks[i].fadeOut = fadeOut
    }
  }
  func sample(_ track: Track, at time: Double) -> Float {
    let pts = track.points
    let last = pts.count - 2
    guard loops, behavior == .interpolatedLoop, fps > 0, time >= pts[last], time < period, last > 0
    else { return track.value(at: time) }
    let start = track.ends.dropLast().last ?? 0
    switch pts[start + 2] {
    case 2: return Float(pts[last + 1])
    case 3: return Float(pts[1])
    default:
      let x = (Float(time) - Float(pts[last])) / (Float(period) - Float(pts[last]))
      let y = Float(pts[last + 1])
      return fmaf(Float(pts[1]) - y, x, y)
    }
  }
  public init(data: Data) throws {
    let file = try JSONDecoder().decode(File.self, from: rigNumbers(data))
    guard file.version == 3, file.meta.duration > 0, file.meta.duration < 86400 else {
      throw ModelError.invalidMotion
    }
    fps = file.meta.fps ?? 0
    guard fps == 0 || (fps >= 0.001 && fps <= 10000) else { throw ModelError.invalidMotion }
    duration = Double(Float(file.meta.duration))
    guard duration > 0 else { throw ModelError.invalidMotion }
    loops = file.meta.loop
    fadeIn = file.meta.fadeInTime.flatMap { $0 >= 0 ? $0 : nil } ?? 1
    fadeOut = file.meta.fadeOutTime.flatMap { $0 >= 0 ? $0 : nil } ?? 1
    events = (file.entries ?? []).sorted { $0.time < $1.time }
    tracks = try file.curves.map {
      try Track(
        $0.segments, id: $0.id, target: $0.target, fadeIn: $0.fadeInTime, fadeOut: $0.fadeOutTime,
        restricted: file.meta.areBeziersRestricted ?? false)
    }
    let segmentCount = tracks.reduce(0) { $0 + $1.ends.count }
    let pointCount = tracks.reduce(0) { $0 + ($1.points.count - $1.ends.count) / 2 }
    func valid(_ declared: Int?, _ actual: Int) -> Bool { declared == nil || declared == actual }
    guard valid(file.meta.curves, tracks.count), valid(file.meta.segments, segmentCount),
      valid(file.meta.points, pointCount), valid(file.meta.events, events.count),
      valid(file.meta.bytes, events.reduce(0) { $0 + $1.value.utf8.count })
    else { throw ModelError.invalidMotion }
  }
}

public struct Expression: Decodable, Sendable {
  public struct Entry: Decodable, Sendable {
    public let id: String
    public let value: Float
    public let blend: String?

    private enum CodingKeys: String, CodingKey {
      case id = "Id"
      case value = "Value"
      case blend = "Blend"
    }
  }

  private enum CodingKeys: String, CodingKey {
    case parameters = "Parameters"
    case fadeInTime = "FadeInTime"
    case fadeOutTime = "FadeOutTime"
  }
  public let parameters: [Entry]
  public let fadeInTime, fadeOutTime: Double?
}

public struct Breath: Sendable {
  public let id: String
  public let offset, amplitude, period, weight: Float
  public init(_ id: String, offset: Float = 0, amplitude: Float, period: Float, weight: Float = 1) {
    self.id = id
    self.offset = offset
    self.amplitude = amplitude
    self.period = period
    self.weight = weight
  }
}

struct Pose: Decodable, Sendable {
  struct Part: Decodable, Sendable {
    let id: String
    let link: [String]?
    private enum CodingKeys: String, CodingKey {
      case id = "Id"
      case link = "Link"
    }
  }
  let groups: [[Part]]
  let fadeInTime: Double?
  @MainActor func apply(_ model: FacetModel, delta: Double) {
    for group in groups {
      let active = group.first(where: { model[parameter: $0.id] > 0.001 })
      guard let selected = active ?? group.first
      else { continue }
      let duration = fadeInTime ?? 0.5
      let opacity: Float =
        active == nil || duration == 0
        ? 1 : min(1, model[part: selected.id] + Float(delta / (duration < 0 ? 0.5 : duration)))
      let hidden = 1 - opacity
      let ceiling = hidden * opacity > 0.15 ? 1 - 0.15 / hidden : hidden
      for part in group {
        let a = part.id == selected.id ? opacity : min(ceiling, model[part: part.id])
        model[part: part.id] = a
        for link in part.link ?? [] { model[part: link] = a }
      }
    }
  }

  private enum CodingKeys: String, CodingKey {
    case groups = "Groups"
    case fadeInTime = "FadeInTime"
  }
}
