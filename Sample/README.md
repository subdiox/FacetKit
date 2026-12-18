# Facet Sample

One SwiftUI app for iPhone, iPad and Mac. Open the included Xcode project after preparing your local dependencies. XcodeGen is only needed to regenerate the project from project.yml.

1. [Download Cubism SDK for Native](https://www.live2d.com/en/sdk/download/native/) and follow the [Core setup instructions](../Documentation/Installation.md) to generate `Vendor/FKCore.xcframework`. Skip this step if you already prepared the package.
2. Choose a local model. For the character shown below, review the [Live2D sample terms](https://www.live2d.com/learn/sample/model-terms/) and get the complete [Hiyori folder](https://github.com/Live2D/CubismNativeSamples/tree/develop/Samples/Resources/Hiyori) from CubismNativeSamples. Keep the textures, motions and model files together.
3. From the FacetKit root, adjust the model path and run the following commands.

```sh
bash Scripts/sample.sh /path/to/Hiyori/Hiyori.model3.json
open Sample/FacetSample.xcodeproj
```

Choose the FacetSample scheme and My Mac, an iPhone simulator or an iPad simulator. Run with Command-R. For physical iOS devices, select your signing team and a unique bundle identifier. The deployment targets are macOS 14.0 and iOS / iPadOS 16.0. See [compatibility](../Documentation/Installation.md#compatibility) for Core linker warnings and tested systems.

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
