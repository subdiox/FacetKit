# Public API

| Type | Purpose |
|---|---|
| `FacetModel` | Load model assets and change parameters and parts. |
| `FacetView` | Present a model or animator in SwiftUI. |
| `FacetMetalView` | Embed the model directly in UIKit or AppKit. |
| `FacetAnimator` | Advance motions, expressions, pose, physics and effects. |
| `FacetRenderer` | Submit a frame to a Metal texture or wait for a snapshot. |

## Ownership and updates

`ModelAsset` is Sendable. Keep the animator, model mutations, GPU resources and views on the main actor. Load once per model URL. The animator loads the referenced motions, expressions, pose and physics data.

Use [SwiftUI](SwiftUI.md), [UIKit](UIKit.md) or [AppKit](AppKit.md) to display a live model. Only one view should advance a given animator. For a second view of the same character, pass `player.model` to the model-only initializer. Use [FacetRenderer](Rendering.md) for offscreen work.

[All guides](../README.md#documentation)
