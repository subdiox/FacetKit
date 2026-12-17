# UIKit

Call this helper once after creating the parent view. Pass the local model manifest URL and retain the returned animator to control playback.

```swift
import UIKit
import FacetKit

@MainActor
func installFacetView(in parent: UIView, from url: URL) async throws -> FacetAnimator {
    let player = try await FacetAnimator.load(from: url)
    player.play("Idle", loop: true)
    let view = FacetMetalView(animator: player)
    view.frame = parent.bounds
    view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    parent.addSubview(view)
    return player
}
```

The view fills the parent using its autoresizing mask. If you use Auto Layout, disable autoresizing mask translation and constrain the four edges instead. Set `view.frameRate` before adding the view to request a lower rate. Actual cadence depends on the display.

The animator initializer advances time automatically. For a second view sharing this animator, use `FacetMetalView(model: player.model)` to avoid double updates. See [motion playback](Animation.md) for control methods.

[All guides](../README.md#documentation)
