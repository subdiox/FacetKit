# Motion playback

Load a manifest with `FacetAnimator.load(from:)`. The keys in `player.motions` are the group names defined by that model. Use `player.play("Idle", index: 0, loop: true)` for simple playback. It returns false if the clip is missing or its priority is insufficient.

## Start at an offset

This example copies the model’s first Idle clip, adjusts its loop and fade behavior, and returns a playback handle. Times are in seconds.

```swift
import FacetKit
import Foundation

@MainActor
func startIdle(_ player: FacetAnimator) -> UUID? {
    guard var clip = player.motions["Idle"]?.first else { return nil }
    clip.loops = true
    clip.loopFadeIn = false
    clip.behavior = .interpolatedLoop
    clip.setFade(for: StandardID.paramAngleX, fadeIn: 0.25, fadeOut: 0.2)
    return player.start(clip, offset: 0.2)
}
```

## Control a clip

| Action | Call |
|---|---|
| Inspect handles and playback state | `player.playbacks` |
| Move to half a second | `player.seek(id, to: 0.5)` |
| Pause or resume one entry | `player.pause(id)` or `player.pause(id, false)` |
| Fade out or remove immediately | `player.stop(id)` or `player.stop(id, immediately: true)` |
| Replace the active clip regardless of priority | `player.play("Idle", loop: true, force: true)` |

Seeking skips intervening events. Use `onEvent` for motion markers. Clip completion runs on removal, including explicit stops. The default `eventLimitPerUpdate` is 65,536. Check `eventsTruncated` after large time jumps.

## Frame updates

An animator-backed view advances time automatically. When driving it yourself, call `player.advance(by: delta)` once per frame with elapsed seconds. Each advance restores the saved parameter baseline. Call `player.saveParameters()` after setting persistent defaults.

The default order is motion, blink, expression, breath, look, physics, pose and lip sync. For motion and physics alone, call `player.scheduler.configure([.motion, .physics])`. Omitted stages and their associated callbacks are disabled. Restore the default order with `player.scheduler.configure(UpdateScheduler.Stage.allCases)`.

See [expressions and lip sync](Expressions.md) and [physics](Physics.md).

[All guides](../README.md#documentation)
