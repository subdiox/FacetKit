<p align="center">
  <img src="Media/FacetKit.png" alt="" width="96">
</p>
<h1 align="center">FacetKit</h1>
<p align="center">Render and animate Cubism models in SwiftUI with Metal on iPhone, iPad and Mac.</p>

<p align="center">
  <img src="https://img.shields.io/badge/Swift-6-F05138" alt="Swift 6">
  <img src="https://img.shields.io/badge/Graphics-Metal-5740EB" alt="Metal">
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-287953" alt="MIT license"></a>
</p>

<p align="center">
  <img src="Media/macOS.png" width="72%" alt="Facet Sample on Mac with Hiyori and playback controls side by side">
  <img src="Media/iPhone.png" width="23.55%" alt="Facet Sample on iPhone with the motion picker and zoom below Hiyori">
</p>

<p align="center">
  <a href="#installation">Install</a> ·
  <a href="Sample/README.md">Run the sample</a> ·
  <a href="Media/iPad.png">iPad screenshot</a> ·
  <a href="#quick-start">Quick start</a> ·
  <a href="#documentation">Documentation</a>
</p>

[Hiyori Momose © Live2D Inc.](https://www.live2d.com/en/learn/sample/model-terms/) · [Character notice](THIRD_PARTY_NOTICES.md#sample-screenshots)

## Features

- Embed a character in SwiftUI, UIKit or AppKit with a single view.
- Play motions, blend expressions and drive gaze, physics and lip sync.
- Render masked meshes and nested layers with Metal, or capture a frame to a texture.

FacetKit is experimental. The runtime uses Cubism Core directly. Only the comparison tools depend on the Cubism Native Framework.

## Performance

On an Apple M4 Pro, FacetKit reduced **median frame time by 15.5–49.8%** across nine models compared with the Cubism Native Framework 5-r.5 Metal renderer.

| Metric | Median reduction | Range across models |
|---|---:|---:|
| Frame time (median) | **29.9%** | 15.5–49.8% |
| Frame time (95th percentile) | **38.8%** | 23.5–52.1% |
| Time to first GPU completion | **26.6%** | 16.9–32.8% |
| Process CPU usage | **34.0%** | 4.3–54.9% |
| Resident memory at end of run | **42.9%** | 33.4–55.7% |
| Peak resident memory | **36.6%** | 30.0–56.0% |

The table summarizes per-model reductions at 1160 × 1052 on macOS 27.3 with Core 6.0.1. Frame timings cover an angle update through GPU completion. The other tests include motion and physics at a 120 Hz target. These short offscreen runs exclude UI and display presentation. [Results by model and methodology](Documentation/Performance.md)

## Requirements

Use Xcode with Swift 6, a Metal-capable device and Cubism Core from the Native SDK (tested with 5-r.5).

| Platform | Deployment target | Sample app tested on |
|---|---|---|
| macOS | 14.0 | macOS 27.3 |
| iOS | 16.0 | iPhone Simulator 17.0 and 18.5 |
| iPadOS | 16.0 | iPad Simulator 17.0 and 18.5 |

The sample builds for all three targets. We have yet to test it on the minimum OS versions or on physical iPhones and iPads. Cubism Core 6.0.1 targets newer OS versions, so the linker emits [version warnings](Documentation/Installation.md#compatibility).

<a id="local-installation"></a>

## Installation

Download [Cubism SDK for Native](https://www.live2d.com/en/sdk/download/native/) ([日本語](https://www.live2d.com/sdk/download/native/)) and unzip it outside the repository. Adjust the path below to the extracted `Core` folder.

```sh
git clone https://github.com/subdiox/FacetKit.git
cd FacetKit
bash Scripts/prepare.sh "$HOME/Downloads/CubismSdkForNative-5-r.5/Core"
swift build
```

The script creates `Vendor/FKCore.xcframework`. In Xcode, use **Add Local Package** to select the prepared FacetKit folder and link the **FacetKit** product. [Folder layout and troubleshooting](Documentation/Installation.md)

## Quick start

Pass the local URL of a `.model3.json` file to `CharacterView`. Keep the model folder intact and use a motion group defined by your model.

```swift
import SwiftUI
import FacetKit

struct CharacterView: View {
    let url: URL
    @State private var player: FacetAnimator?
    @State private var failure: String?

    var body: some View {
        Group {
            if let player { FacetView(animator: player) }
            else if let failure { Text(failure) }
            else { ProgressView() }
        }
        .task(id: url) {
            player = nil
            failure = nil
            do {
                let loaded = try await FacetAnimator.load(from: url)
                guard !Task.isCancelled else { return }
                loaded.play("Idle", loop: true)
                player = loaded
            } catch {
                if !Task.isCancelled { failure = error.localizedDescription }
            }
        }
    }
}
```

## Sample app

[Run Facet Sample on iPhone, iPad or Mac](Sample/README.md) to switch motions, guide the character’s gaze and adjust zoom and frame rate.

## Documentation

| Topic | Guides |
|---|---|
| Setup | [Installation](Documentation/Installation.md) · [Public API](Documentation/API.md) |
| Views | [SwiftUI](Documentation/SwiftUI.md) · [UIKit](Documentation/UIKit.md) · [AppKit](Documentation/AppKit.md) |
| Animation | [Motion playback](Documentation/Animation.md) · [Expressions and lip sync](Documentation/Expressions.md) · [Physics](Documentation/Physics.md) |
| Metal | [Rendering and snapshots](Documentation/Rendering.md) · [Performance](Documentation/Performance.md) · [Raw measurements](Documentation/Samples.md) |
| Testing | [Verification](Documentation/Verification.md) · [Coverage](Documentation/Coverage.md) · [Framework comparisons](Documentation/Parity.md) |

## License

Original FacetKit and sample code is available under the [MIT License](LICENSE). See [third-party notices](THIRD_PARTY_NOTICES.md) for Cubism Core, the optional Framework and models.
