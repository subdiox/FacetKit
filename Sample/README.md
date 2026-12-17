# Facet Sample

One SwiftUI app for iPhone, iPad and Mac. Open the included Xcode project after preparing your local dependencies. XcodeGen is only needed to regenerate the project from project.yml.

From the FacetKit root, with Xcode installed and selected, run the following commands. Skip the first if Vendor/FKCore.xcframework already exists.

```sh
bash Scripts/prepare.sh /path/to/CubismSdkForNative-5-r.5/Core
bash Scripts/sample.sh /path/to/Hiyori/Hiyori.model3.json
open Sample/FacetSample.xcodeproj
```

Choose the FacetSample scheme and My Mac, an iPhone simulator or an iPad simulator. Run with Command-R. For physical iOS devices, select your signing team and a unique bundle identifier. The minimum systems are macOS 15.7 and iOS or iPadOS 26.2.

Use a trusted, dedicated model folder. The staging script copies its **entire contents** into Sample/Models/Character, preserving relative paths. To switch models, move that directory outside Sample/Models and rerun the script. The ZIP excludes Sample/Models and Vendor. Built apps contain local assets and Core. See [third-party notices](../THIRD_PARTY_NOTICES.md) before sharing a build.

## iPad preview

<p align="center">
  <img src="../Media/iPad.png" width="468" alt="Hiyori in the iPad simulator with a side panel for playback, zoom and frame rate">
</p>

[Hiyori Momose © Live2D Inc.](https://www.live2d.com/en/learn/sample/model-terms/) · [Character notice](../THIRD_PARTY_NOTICES.md#sample-screenshots)

## Try it

* The first Idle clip loops on launch if available. Use the arrows or menu to switch clips. Pause freezes the animation clock. A model without clips has no clip menu.
* Drag on the model during playback for gaze tracking on compatible rigs. Adjust Zoom to reframe the model.
* Target FPS requests 30, 60 or 120. The display and system determine actual cadence. Reduce Motion starts paused and limits rendering to 30.
* Resize the Mac window or change available space on iPad to test how controls move between the side and bottom. On small windows the panel scrolls.

The app uses local assets and does not request a microphone, capture audio or require a network connection.

## Artwork

The app icon is included in Assets.xcassets. Run `swift Scripts/Icon.swift` from the package root to regenerate the iOS, iPadOS, macOS and README icons from the same geometry.
