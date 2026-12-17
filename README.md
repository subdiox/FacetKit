<p align="center">
  <img src="Media/FacetKit.png" alt="" width="96">
</p>
<h1 align="center">FacetKit</h1>
<p align="center">Render and animate Cubism models in SwiftUI with Metal on iPhone, iPad and Mac.</p>

<p align="center">
  <img src="Media/macOS.png" width="72%" alt="Facet Sample on Mac with Hiyori and playback controls side by side">
  <img src="Media/iPhone.png" width="23.55%" alt="Facet Sample on iPhone with the motion picker and zoom below Hiyori">
</p>

<p align="center">
  <a href="#local-installation">Install</a> ·
  <a href="Sample/README.md">Run the sample</a> ·
  <a href="Media/iPad.png">iPad screenshot</a> ·
  <a href="#performance">Performance</a>
</p>

[Hiyori Momose © Live2D Inc.](https://www.live2d.com/en/learn/sample/model-terms/) · [Character notice](THIRD_PARTY_NOTICES.md#sample-screenshots)

FacetKit is an experimental Swift 6 package. Its Metal renderer uses the Cubism Core C API. Only the comparison tools link the official Native Framework. See [feature coverage](Documentation/Coverage.md) and [blend and motion tests](Documentation/Parity.md).

## Performance

Across nine models on an Apple M4 Pro, FacetKit reduced median frame time by **15.5–49.8%** compared with the Cubism Native Framework 5-r.5 Metal renderer. Both used Cubism Core 6.0.1 at 1160 × 1052 on macOS 27.3.

| Metric | Median reduction | Range across models |
|---|---:|---:|
| Frame time (median) | **29.9%** | 15.5–49.8% |
| Frame time (95th percentile) | **38.8%** | 23.5–52.1% |
| Time to first GPU completion | **26.6%** | 16.9–32.8% |
| Process CPU usage | **34.0%** | 4.3–54.9% |
| Resident memory at end of run | **42.9%** | 33.4–55.7% |
| Peak resident memory | **36.6%** | 30.0–56.0% |

For **Hiyori**, the model shown above, CPU usage fell from 11.13% to 6.16% of one core and resident memory fell from 74.3 to 49.0 MiB.

Each row summarizes the percentage reduction calculated separately for each model. Frame timings cover an angle update through GPU completion. The other measurements include motion playback and physics at a 120 Hz target. These short, offscreen tests exclude UI and display presentation. Results on iPhone and iPad may differ.

[Per-model results and reproduction steps](Documentation/Performance.md) · [Raw measurements](Documentation/Samples.md)

## Local installation

Use a Mac with Xcode installed and selected. FacetKit targets macOS 15.7 and iOS / iPadOS 26.2 or later. You supply Cubism Core separately.

### 1. Download Cubism Core

1. Open Live2D’s **[Cubism SDK for Native download page](https://www.live2d.com/en/sdk/download/native/)** ([日本語](https://www.live2d.com/sdk/download/native/)). Core comes inside the Native SDK.
2. Review the license agreements, complete the download form and download the SDK. FacetKit was tested with **5-r.5**. Check **Download Older Versions** if the current version differs.
3. Unzip the SDK anywhere outside this repository. The commands below assume you kept it in Downloads. Look for the folder containing both `include` and `lib`.

```text
~/Downloads/CubismSdkForNative-5-r.5/
└── Core/                         ← pass this folder to prepare.sh
    ├── include/Live2DCubismCore.h
    └── lib/
        ├── macos/
        └── ios/
```

### 2. Prepare the local package

Clone FacetKit once. If you already have a checkout, open its root directory in Terminal and skip these two commands.

```sh
git clone https://github.com/subdiox/FacetKit.git
cd FacetKit
```

Adjust the path to match your extracted folder name. Keep the final `/Core`.

```sh
bash Scripts/prepare.sh "$HOME/Downloads/CubismSdkForNative-5-r.5/Core"
swift build
```

The script reads the headers and static libraries for Mac, iOS devices and the simulator. It creates **`FacetKit/Vendor/FKCore.xcframework`** automatically. Leave the downloaded SDK in place and keep the generated framework out of Git.

* **Missing XCFramework in Xcode?** Run the script before opening the sample or adding the package. Check for `Vendor/FKCore.xcframework/Info.plist` in your checkout.
* **Missing header or library?** Check the directory tree above. The script needs both platform folders even for a Mac-only build.
* **Updating Core?** Move the existing `Vendor/FKCore.xcframework` aside, rerun the script with the new Core path and rebuild.

### 3. Add FacetKit to your app

In Xcode, choose **Add Local Package**, select the FacetKit folder containing `Package.swift` and link the **FacetKit** product. In a Swift package, use `.package(path: "../FacetKit")` if the two projects are siblings. Adding the GitHub URL alone skips the local Core preparation step.

## Sample app

[Run the SwiftUI sample on iPhone, iPad or Mac](Sample/README.md). After preparing Core, stage a local model with `bash Scripts/sample.sh /path/to/Hiyori/Hiyori.model3.json` and open `Sample/FacetSample.xcodeproj`.

## License

Original FacetKit and sample code is available under the [MIT License](LICENSE). See [third-party notices](THIRD_PARTY_NOTICES.md) for Cubism Core, the optional Framework and models.

## Public API

| Type | Purpose |
|---|---|
| `FacetModel` | Load model assets and change parameters and parts. |
| `FacetView` | Present a model or animator in SwiftUI. |
| `FacetMetalView` | Embed the model directly in UIKit or AppKit. |
| `FacetAnimator` | Advance motions, expressions, pose, physics and effects. |
| `FacetRenderer` | Submit a frame to a Metal texture or wait for a snapshot. |

For a static model in an async main-actor context:

```swift
import FacetKit

let model = try await FacetModel.load(from: url)
let view = FacetView(model: model)
let renderer = FacetRenderer(model: model)
try renderer.snapshot(to: texture)
```

Use a single-sample BGRA8Unorm render-target texture on the model's device. For animation, use `FacetAnimator.load(from:)` and one of the views below.

## SwiftUI

Include a model folder as a folder resource, keeping its relative paths intact. Use local files from a trusted source.

```swift
import SwiftUI
import FacetKit

struct Character: View {
    let url: URL
    @State private var player: FacetAnimator?
    @State private var errorMessage: String?

    var body: some View {
        Group {
            if let player {
                FacetView(animator: player)
                    .accessibilityLabel("Conversation partner")
            } else if let errorMessage {
                Text(errorMessage)
            } else {
                ProgressView()
            }
        }
        .task(id: url) {
            player = nil
            errorMessage = nil
            do {
                let loaded = try await FacetAnimator.load(from: url)
                try Task.checkCancellation()
                loaded.play("Idle", loop: true)
                player = loaded
            } catch is CancellationError {
                return
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }
}
```

## UIKit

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

FacetMetalView also works as an AppKit MTKView. One view should advance a player. For multiple displays of the same player, drive time once and attach additional views using FacetMetalView(model:). Request a lower frameRate for a smaller energy budget. The display ultimately controls delivery.

ModelAsset is Sendable. The animator, mutable parameters, GPU resources and views are main-actor isolated. Set player.lipSync to a normalized value or nil to return control to motion curves. Supply audio analysis in the host app. No microphone, recording, networking or MotionSync dependency is included. Use the final scheduler phase for model-specific parameters such as individual vowels.

## Playback and inspection

Use `bash Scripts/shaders.sh` before building to precompile the default macOS Apple GPU shaders with the installed Metal toolchain. This optional step writes a local header under Vendor. Runtime compilation remains available when that file is absent or stale. Check `model.usesOfflineShaders` at runtime.

```swift
let player = try await FacetAnimator.load(from: url)
let model = player.model
player.physics?.stabilize(model)
if var clip = player.motions["Idle"]?.first {
    clip.loops = true
    clip.loopFadeIn = false
    clip.behavior = .interpolatedLoop
    clip.setFade(for: StandardID.paramAngleX, fadeIn: 0.25, fadeOut: 0.2)
    if let id = player.start(clip, offset: 0.2) {
        player.seek(id, to: 0.5)
    }
}
player.scheduler.configure([.motion, .blink, .expression, .breath, .look, .physics, .pose, .lipSync])
let view = FacetMetalView(animator: player)
```

Use `player.playbacks` to inspect active handles and `pause(_:_:)` or `stop(_:immediately:)` for individual entries. Clip completion runs on removal, including explicit stops. Seeking skips intervening events. The event safety limit defaults to 65,536 per update. Check `eventsTruncated` after large time jumps. Set `blinkIDs`, `lipSyncIDs`, `accelerationBindings` or `randomizeBlink` to customize effects.

`model.drawable(_:)` and `offscreen(at:)` copy the current geometry and Core state for inspection. Avoid polling these large snapshots on the render path. Use `bind(_:at:)` for a same-device sampleable texture. Use `recreated(using:on:)` to rebuild on a different device and recreate the associated view and animator.

For mask diagnostics, call `try model.configureMaskAtlas(side: 2048, columns: 4, highPrecision: true)`, then render and wait for completion. Inspect `maskAtlas` and `maskCell(drawable:)` before submitting the next frame. A side of zero restores automatic masking. Use `releaseRenderTargets()` to discard temporary textures between sessions. See [the physics comparison](Documentation/Physics.md) for the optional parity tests.

## Verification

Run from the package directory. The environment variables enable the local model tests. Leave FK_KEI unset if that model is unavailable.

```sh
export FK_RESOURCES=/path/to/CubismNativeSamples/Samples/Resources
export FK_KEI=/path/to/kei_vowels_pro.model3.json
bash Scripts/verify.sh
bash Scripts/simulator.sh "$FK_RESOURCES/Hiyori" 'platform=iOS Simulator,name=iPhone 18 Pro,OS=27.0'
bash Scripts/source-archive.sh
```

The simulator test stages a temporary copy of Hiyori under the ignored build directory. Select an installed simulator on your Mac. The source archive excludes Vendor, build products and local assets.
