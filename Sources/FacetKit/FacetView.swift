import MetalKit
import SwiftUI

@MainActor private final class Ticker: NSObject {
  weak var view: FacetMetalView?
  @objc func tick(_ link: CADisplayLink) {
    guard let view else {
      link.invalidate()
      return
    }
    view.display(at: link.targetTimestamp)
  }
}

/// A UIView on iOS and NSView on macOS. Mutate the model on the main actor.
@MainActor public final class FacetMetalView: MTKView {
  public let model: FacetModel
  public let renderer: FacetRenderer
  public var update: (@MainActor (FacetModel, TimeInterval) -> Void)?
  public var frameRate = 120 { didSet { configureRate() } }
  private var link: CADisplayLink?
  private var deadline: CFTimeInterval = 0
  private var previous: CFTimeInterval?
  private var lastVisible: CFTimeInterval?
  private var screenRate = 0
  public init(model: FacetModel) {
    self.model = model
    self.renderer = FacetRenderer(model: model)
    super.init(frame: .zero, device: model.device)
    isPaused = true
    framebufferOnly =
      model.device.supportsFamily(.apple4) && model.device.areRasterOrderGroupsSupported
    clearColor = MTLClearColorMake(0, 0, 0, 0)
    #if os(iOS)
      isOpaque = false
    #else
      layer?.isOpaque = false
    #endif
  }
  @available(*, unavailable) required init(coder: NSCoder) { fatalError() }
  private func configureRate() {
    #if os(iOS)
      let maxRate = window?.windowScene?.screen.maximumFramesPerSecond ?? 60
    #else
      let maxRate = window?.screen?.maximumFramesPerSecond ?? 60
    #endif
    screenRate = maxRate
    let fps = Float(min(max(1, maxRate), max(1, frameRate)))
    link?.preferredFrameRateRange = CAFrameRateRange(minimum: fps, maximum: fps, preferred: fps)
  }
  private func attach() {
    link?.invalidate()
    link = nil
    previous = nil
    lastVisible = nil
    guard window != nil else { return }
    let target = Ticker()
    target.view = self
    #if os(iOS)
      link = CADisplayLink(target: target, selector: #selector(Ticker.tick))
    #else
      link = displayLink(target: target, selector: #selector(Ticker.tick))
    #endif
    configureRate()
    link?.add(to: .main, forMode: .common)
  }
  #if os(iOS)
    public override func didMoveToWindow() {
      super.didMoveToWindow()
      attach()
    }
  #else
    public override func viewDidMoveToWindow() {
      super.viewDidMoveToWindow()
      attach()
    }
  #endif
  fileprivate func display(at time: CFTimeInterval) {
    guard !isHidden, window != nil else {
      previous = nil
      return
    }
    #if os(macOS)
      if window?.screen?.maximumFramesPerSecond != screenRate { configureRate() }
      if window?.occlusionState.contains(.visible) == true {
        lastVisible = time
      } else if lastVisible.map({ time - $0 >= 0.1 }) ?? true {
        previous = nil
        return
      }
    #endif
    let delta = max(0, time - (previous ?? time))
    previous = time
    deadline = time
    update?(model, delta)
    draw()
    deadline = 0
  }
  public override func draw(_ rect: CGRect) {
    guard let drawable = currentDrawable else { return }
    renderer.render(to: drawable.texture, drawable: drawable, deadline: deadline)
  }
}

@MainActor public struct FacetView: View {
  let model: FacetModel
  let frameRate: Int
  let update: (@MainActor (FacetModel, TimeInterval) -> Void)?
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  public init(
    model: FacetModel, frameRate: Int = 120,
    update: (@MainActor (FacetModel, TimeInterval) -> Void)? = nil
  ) {
    self.model = model
    self.frameRate = frameRate
    self.update = update
  }
  public var body: some View {
    NativeFacetView(
      model: model, frameRate: reduceMotion ? min(30, frameRate) : frameRate, update: update
    )
    .id(ObjectIdentifier(model))
  }
}

@MainActor private struct NativeFacetView {
  let model: FacetModel
  let frameRate: Int
  let update: (@MainActor (FacetModel, TimeInterval) -> Void)?
  func configure(_ view: FacetMetalView) {
    if view.frameRate != frameRate { view.frameRate = frameRate }
    view.update = update
  }
}
#if os(iOS)
  extension NativeFacetView: UIViewRepresentable {
    func makeUIView(context: Context) -> FacetMetalView { FacetMetalView(model: model) }
    func updateUIView(_ view: FacetMetalView, context: Context) { configure(view) }
  }
#else
  extension NativeFacetView: NSViewRepresentable {
    func makeNSView(context: Context) -> FacetMetalView { FacetMetalView(model: model) }
    func updateNSView(_ view: FacetMetalView, context: Context) { configure(view) }
  }
#endif
