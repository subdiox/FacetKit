import Foundation
import simd

/// Map normalized gaze to any rig parameter, including cross-axis head tilt.
public struct Look: Sendable {
  public var id: String
  public var x, y, xy: Float
  public init(_ id: String, x: Float = 0, y: Float = 0, xy: Float = 0) {
    self.id = id
    self.x = x
    self.y = y
    self.xy = xy
  }
}

public struct Blink: Sendable {
  public var interval: Double
  public var closing: Double
  public var closed: Double
  public var opening: Double
  public init(
    interval: Double = 4, closing: Double = 0.1, closed: Double = 0.05, opening: Double = 0.15
  ) {
    self.interval = interval
    self.closing = closing
    self.closed = closed
    self.opening = opening
  }
  public func openness(at time: Double) -> Float {
    let duration = max(0, closing) + max(0, closed) + max(0, opening)
    let period = max(duration, interval)
    guard time >= 0, period > 0 else { return 1 }
    let phase = time.truncatingRemainder(dividingBy: period) - (period - duration)
    if phase < 0 { return 1 }
    if phase < closing { return Float(1 - phase / closing) }
    let rise = phase - max(0, closing) - max(0, closed)
    if rise < 0 { return 0 }
    return opening > 0 ? min(1, Float(rise / opening)) : 1
  }
}

/// Custom updates are ordered by phase and priority, with registration order breaking ties.
@MainActor public final class UpdateScheduler {
  public enum Stage: CaseIterable, Sendable {
    case motion, blink, expression, breath, look, physics, pose, lipSync
  }
  public private(set) var stages = Stage.allCases
  /// Omitted stages are disabled. A stage can execute at most once per update.
  public func configure(_ order: [Stage]) {
    var seen = Set<Stage>()
    stages = order.filter { seen.insert($0).inserted }
  }
  public enum Phase: Sendable {
    case beforeMotion, afterMotion, afterExpression, beforePhysics, afterPhysics, final
  }
  private struct Entry {
    let id: UUID
    let phase: Phase
    let priority: Int
    let update: @MainActor (FacetModel, Double) -> Void
  }
  private var entries = [Entry]()
  public init() {}
  @discardableResult public func add(
    _ phase: Phase, priority: Int = 0, update: @escaping @MainActor (FacetModel, Double) -> Void
  ) -> UUID {
    let id = UUID()
    let index = entries.firstIndex { $0.priority > priority } ?? entries.endIndex
    entries.insert(.init(id: id, phase: phase, priority: priority, update: update), at: index)
    return id
  }
  public func remove(_ id: UUID) { entries.removeAll { $0.id == id } }
  public func removeAll() { entries.removeAll() }
  func run(_ phase: Phase, _ model: FacetModel, _ delta: Double) {
    for entry in entries where entry.phase == phase { entry.update(model, delta) }
  }
}

public struct GazeTracker: Sendable {
  public private(set) var position = SIMD2<Float>.zero
  private var velocity = SIMD2<Float>.zero
  private var started = false
  public init() {}
  public mutating func update(toward target: SIMD2<Float>, delta: Float) {
    guard delta > 0, delta.isFinite, target.x.isFinite, target.y.isFinite else { return }
    guard started else {
      started = true
      return
    }
    let diff = target - position
    guard abs(diff.x) > 0.01 || abs(diff.y) > 0.01 else { return }
    let speed: Float = 4 / 30
    let a = delta * speed / 0.15
    let distance = simd_length(diff)
    let change = speed * diff / distance - velocity
    let magnitude = simd_length(change)
    velocity += magnitude > a ? change * (a / magnitude) : change
    let limit = (sqrt(a * a + 8 * a * distance) - a) / 2
    let current = simd_length(velocity)
    if current > limit { velocity *= limit / current }
    position += velocity
  }
}
