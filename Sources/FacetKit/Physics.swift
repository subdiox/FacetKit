import Foundation
import simd

/// Fixed-step particle chains driven by physics3.json.
@MainActor public final class PhysicsRig {
  private typealias Point = SIMD2<Float>
  private struct Vector: Decodable {
    let X, Y: Float
    var point: Point { Point(X, Y) }
  }
  private struct Reference: Decodable { let Id: String }
  private struct Input: Decodable {
    let Source: Reference
    let Weight: Float
    let `Type`: String
    let Reflect: Bool
  }
  private struct Output: Decodable {
    let Destination: Reference
    let VertexIndex: Int
    let Scale, Weight: Float
    let `Type`: String
    let Reflect: Bool
  }
  private struct Particle: Decodable {
    let Position: Vector
    let Mobility, Delay, Acceleration, Radius: Float
  }
  private struct Range: Decodable { let Minimum, Maximum, Default: Float }
  private struct Norm: Decodable { let Position, Angle: Range }
  private struct Chain: Decodable {
    let Input: [Input]
    let Output: [Output]
    let Vertices: [Particle]
    let Normalization: Norm
  }
  private struct Document: Decodable {
    struct Forces: Decodable { let Gravity, Wind: Vector }
    struct Metadata: Decodable {
      let Fps: Float?
      let EffectiveForces: Forces
    }
    let Meta: Metadata
    let PhysicsSettings: [Chain]
  }
  private struct State {
    var axis = Point(0, 1)
    var positions, velocities: [Point]
    var last, current: [Float]
    init(_ chain: Chain) {
      var height: Float = 0
      positions = chain.Vertices.enumerated().map { i, v in
        if i > 0 { height += v.Radius }
        return Point(0, height)
      }
      velocities = Array(repeating: .zero, count: positions.count)
      current = Array(repeating: 0, count: chain.Output.count)
      last = current
    }
  }
  public var gravity: SIMD2<Float>
  public var wind: SIMD2<Float>
  private let chains: [Chain]
  private var states: [State]
  public let fps: Float
  public var chainCount: Int { chains.count }
  public struct Strand: Sendable {
    public let inputs, outputs: [String]
    public let positions, velocities: [SIMD2<Float>]
  }
  public func strand(at index: Int) -> Strand? {
    guard chains.indices.contains(index) else { return nil }
    let c = chains[index]
    let s = states[index]
    return Strand(
      inputs: c.Input.map { $0.Source.Id }, outputs: c.Output.map { $0.Destination.Id },
      positions: s.positions, velocities: s.velocities)
  }
  private var accumulator: Float = 0
  private weak var owner: FacetModel?
  private var cached = [Float](), work = [Float](), limits = [SIMD3<Float>]()
  private var activeIndices = [Int]()
  private var inputs = [[Int]](), outputs = [[Int]]()
  private var initialized = false
  public init(data: Data) throws {
    let doc = try JSONDecoder().decode(Document.self, from: rigNumbers(data))
    fps = max(0, doc.Meta.Fps ?? 0)
    guard fps <= 1000 else { throw ModelError.invalidPhysics }
    for chain in doc.PhysicsSettings {
      guard !chain.Vertices.isEmpty,
        chain.Output.allSatisfy({ $0.VertexIndex > 0 && $0.VertexIndex < chain.Vertices.count })
      else { throw ModelError.invalidPhysics }
    }
    gravity = Point(0, -1)
    wind = .zero
    chains = doc.PhysicsSettings
    states = chains.map(State.init)
  }
  public func reset() {
    gravity = Point(0, -1)
    wind = .zero
    clearHistory()
  }
  private func clearHistory() {
    states = chains.map(State.init)
    accumulator = 0
    owner = nil
    initialized = false
  }
  private func bind(_ model: FacetModel) {
    if owner === model { return }
    clearHistory()
    owner = model
    let ids = model.parameterIDs
    let lookup = Dictionary(ids.enumerated().map { ($1, $0) }, uniquingKeysWith: min)
    inputs = chains.map { $0.Input.map { lookup[$0.Source.Id] ?? -1 } }
    outputs = chains.map { $0.Output.map { lookup[$0.Destination.Id] ?? -1 } }
    // Only these slots can be consumed by another strand.
    activeIndices = Set(inputs.joined().filter { $0 >= 0 }).sorted()
    limits = ids.map { model.limits(for: $0) }
    cached = ids.map { model[parameter: $0] }
    work = cached
  }
  public func stabilize(_ model: FacetModel) {
    owner = nil
    bind(model)
    tick(0)
    publish(model, 0)
  }
  public func advance(_ model: FacetModel, by delta: Double) {
    let dt = Float(delta)
    guard dt.isFinite, dt > 0 else { return }
    bind(model)
    accumulator += dt
    if accumulator > 5 { accumulator = 0 }
    let step = fps > 0 ? 1 / fps : dt
    while accumulator >= step {
      let w = step / accumulator
      for i in activeIndices {
        let value = fmaf(cached[i], 1 - w, model.nativeRenderer.parameter(i) * w)
        cached[i] = value
        work[i] = value
      }
      tick(step)
      accumulator -= step
    }
    if initialized { publish(model, accumulator / step) }
  }
  private func blend(_ o: Output, _ raw: Float, _ old: Float, _ i: Int) -> Float {
    let w = o.Weight / 100
    // Native 5-r.5 reads Scale into the angle channel only.
    let value = min(limits[i].z, max(limits[i].x, o.Type == "Angle" ? raw * o.Scale : 0))
    return w >= 1 ? value : fmaf(old, 1 - w, value * w)
  }
  private func publish(_ model: FacetModel, _ w: Float) {
    for k in chains.indices {
      for (j, o) in chains[k].Output.enumerated() {
        let i = outputs[k][j]
        guard i >= 0 else { continue }
        let raw = fmaf(states[k].last[j], 1 - w, states[k].current[j] * w)
        model.nativeRenderer.setParameter(
          i, value: blend(o, raw, model.nativeRenderer.parameter(i), i))
      }
    }
  }
  private static func unit(_ p: Point) -> Point {
    let length = sqrtf(fmaf(p.x, p.x, p.y * p.y))
    return length > 0 ? p / length : .zero
  }
  private static func angle(_ a: Point, _ b: Point) -> Float {
    let v = atan2f(b.y, b.x) - atan2f(a.y, a.x)
    let pi = Float(Double.pi)
    return v > pi ? v - 2 * pi : v < -pi ? v + 2 * pi : v
  }
  // The second component intentionally depends on the updated first component.
  private static func turn(_ p: Point, _ radians: Float) -> Point {
    var s: Float = 0
    var c: Float = 0
    __sincosf(radians, &s, &c)
    let x = fmaf(p.x, c, -p.y * s)
    return Point(x, fmaf(x, s, p.y * c))
  }
  private func tick(_ dt: Float) {
    initialized = true
    for (k, c) in chains.enumerated() {
      var root = Point.zero
      var degrees: Float = 0
      for (j, input) in c.Input.enumerated() {
        let i = inputs[k][j]
        guard i >= 0 else { continue }
        let l = limits[i]
        let center = l.x + (l.z - l.x) / 2
        let n = input.Type == "Angle" ? c.Normalization.Angle : c.Normalization.Position
        let diff = work[i] - center
        let span = (diff > 0 ? l.z : l.x) - center
        let target = diff > 0 ? max(n.Minimum, n.Maximum) : min(n.Minimum, n.Maximum)
        let normalized = span == 0 ? n.Default : diff * ((target - n.Default) / span) + n.Default
        let value = input.Reflect ? normalized : -normalized
        let weight = input.Weight / 100
        switch input.Type {
        case "X": root.x = fmaf(value, weight, root.x)
        case "Y": root.y = fmaf(value, weight, root.y)
        default: degrees = fmaf(value, weight, degrees)
        }
      }
      Self.solve(c, &states[k], dt, root, degrees / 180 * Float(Double.pi), gravity, wind)
      for (j, o) in c.Output.enumerated() {
        let i = outputs[k][j]
        if i >= 0 { work[i] = blend(o, states[k].current[j], work[i], i) }
      }
    }
  }
  private static func solve(
    _ c: Chain, _ state: inout State, _ dt: Float, _ root: Point, _ r: Float, _ gravity: Point,
    _ wind: Point
  ) {
    var s: Float = 0
    var cosine: Float = 0
    __sincosf(r, &s, &cosine)
    let axis = unit(Point(s, cosine))
    let rotation = angle(state.axis, axis) / 5
    state.axis = axis
    state.positions[0] = turn(root, -r)
    for j in 1..<c.Vertices.count {
      let v = c.Vertices[j]
      let old = state.positions[j]
      let parent = state.positions[j - 1]
      let delay = v.Delay * dt * 30
      let force = axis * v.Acceleration + wind
      let pos = parent + turn(old - parent, rotation)
      let next = pos + state.velocities[j] * delay + force * delay * delay
      let direction = unit(dt == 0 ? force : next - parent)
      var point = parent + direction * v.Radius
      if abs(point.x) < 0.001 * c.Normalization.Position.Maximum { point.x = 0 }
      state.positions[j] = point
      if delay != 0 { state.velocities[j] = (point - old) / delay * v.Mobility }
    }
    for (j, o) in c.Output.enumerated() {
      let n = o.VertexIndex
      let seg = state.positions[n] - state.positions[n - 1]
      let prev = n > 1 ? state.positions[n - 1] - state.positions[n - 2] : -gravity
      let raw =
        (o.Type == "X" ? seg.x : o.Type == "Y" ? seg.y : angle(prev, seg)) * (o.Reflect ? -1 : 1)
      state.last[j] = dt == 0 ? raw : state.current[j]
      state.current[j] = raw
    }
  }
}
