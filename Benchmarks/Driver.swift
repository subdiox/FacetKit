import FKNative
import Foundation
import Metal

@MainActor private final class Driver {
  let model: FacetModel
  var player: FacetAnimator?
  let rig: PhysicsRig
  init(_ native: FKRenderer, _ device: MTLDevice, _ manifest: Data, _ physics: Data) throws {
    model = FacetModel(
      renderer: native, device: device,
      manifest: try JSONDecoder().decode(ModelAsset.Manifest.self, from: manifest))
    rig = try PhysicsRig(data: physics)
    rig.stabilize(model)
  }
}
@MainActor @_cdecl("FKCreateRig")
public func makeRig(
  _ native: FKRenderer, _ device: MTLDevice, _ manifest: NSData, _ physics: NSData
) -> UnsafeMutableRawPointer? {
  guard let driver = try? Driver(native, device, manifest as Data, physics as Data) else {
    return nil
  }
  return Unmanaged.passRetained(driver).toOpaque()
}
@MainActor @_cdecl("FKStepRig")
public func stepRig(_ pointer: UnsafeMutableRawPointer, _ dt: Float) {
  let driver = Unmanaged<Driver>.fromOpaque(pointer).takeUnretainedValue()
  if let player = driver.player {
    player.advance(by: Double(dt))
  } else {
    driver.rig.advance(driver.model, by: Double(dt))
  }
}
@MainActor @_cdecl("FKDropRig")
public func dropRig(_ pointer: UnsafeMutableRawPointer) {
  Unmanaged<Driver>.fromOpaque(pointer).release()
}

@MainActor @_cdecl("FKPlayClip")
public func playClip(_ pointer: UnsafeMutableRawPointer, _ data: NSData) -> Bool {
  let driver = Unmanaged<Driver>.fromOpaque(pointer).takeUnretainedValue()
  guard var clip = try? Motion(data: data as Data) else { return false }
  clip.loops = true
  let player = FacetAnimator(model: driver.model)
  player.physics = driver.rig
  player.scheduler.configure([.motion, .physics])
  driver.player = player
  return player.play(clip)
}
