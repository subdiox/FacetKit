# SwiftUI

Include a trusted model directory as a folder resource, preserving all paths relative to the manifest. The [quick start](../README.md#quick-start) defines `CharacterView`. The example below uses that view and looks for a bundled Hiyori folder.

```swift
import SwiftUI

struct CharacterScreen: View {
    var body: some View {
        if let url = Bundle.main.url(forResource: "Hiyori", withExtension: "model3.json",
                                     subdirectory: "Hiyori") {
            CharacterView(url: url)
                .accessibilityLabel("Conversation partner")
        } else {
            Text("Hiyori.model3.json is missing from the Hiyori folder.")
        }
    }
}
```

## Switching characters

Pass a different URL to `CharacterView`. The `.task(id: url)` in the quick start cancels the previous load and clears the old player. Checking cancellation before assigning the new player prevents a slow previous request from replacing the current selection.

## Pause and frame rate

`FacetView(animator: player, frameRate: 60)` advances the animator for you. To pause the whole animation clock, use the model initializer with an update closure instead.

```swift
import FacetKit
import SwiftUI

struct PlaybackView: View {
    let player: FacetAnimator
    @State private var paused = false

    var body: some View {
        VStack {
            FacetView(model: player.model, frameRate: paused ? 5 : 60) { _, delta in
                if !paused { player.advance(by: delta) }
            }
            Button(paused ? "Play" : "Pause") { paused.toggle() }
        }
    }
}
```

The view still draws while paused. Reduce Motion caps the requested frame rate at 30. For gaze input and a responsive layout, see the [sample stage](../Sample/App/Stage.swift) and [studio](../Sample/App/Studio.swift).

[All guides](../README.md#documentation)
