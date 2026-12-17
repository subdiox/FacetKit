# Expressions, gaze and lip sync

## Choose an expression

Read `player.expressions.keys` after loading the model. Names come from the manifest, with the file path as a fallback. Some models have no expression files. Check the name before switching because an unknown name also fades out the current expression.

```swift
import FacetKit

@MainActor
func selectExpression(_ name: String?, on player: FacetAnimator) {
    if let name, player.expressions[name] == nil { return }
    player.express(name)
}
```

Pass `nil` to clear an expression. The animator blends Add, Multiply and Overwrite channels as it advances. Keep the `.expression` stage enabled when customizing the [update order](Animation.md#frame-updates).

## Eyes and movement

Set `player.gaze` to a normalized point with the origin at the center and positive Y pointing up. Return to `.zero` when the drag ends. See [Stage.swift](../Sample/App/Stage.swift). Enable `player.automaticBlink` and optionally `player.randomizeBlink` for procedural blinks. Use `blinkIDs` to override the manifest group and `accelerationBindings` to map acceleration to model parameters.

## Drive the mouth

Supply a normalized Float from your own audio analysis on the main actor. FacetKit does not capture or record audio, connect to a network or include MotionSync.

```swift
import FacetKit

@MainActor
func updateMouth(_ openness: Float?, on player: FacetAnimator) {
    player.lipSync = openness.map { min(1, max(0, $0)) }
}
```

Zero explicitly closes a standard mouth. Pass `nil` to return control to the motion curves. Check `player.lipSyncIDs` if nothing moves. Set it to your model’s mouth parameter IDs when the manifest has no LipSync group. For custom vowel parameters, register an update with `player.scheduler.add(.final)` and remove the returned handle with `player.scheduler.remove(_:)` when done.

[All guides](../README.md#documentation)
