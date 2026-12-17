# Local installation

Use a Mac with Xcode installed and selected. FacetKit targets macOS 15.7 and iOS / iPadOS 26.2 or later. You supply Cubism Core separately.

## 1. Download Cubism Core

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

## 2. Prepare the local package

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

## 3. Add FacetKit to your app

In Xcode, choose **Add Local Package**, select the FacetKit folder containing `Package.swift` and link the **FacetKit** product. In a Swift package, use `.package(path: "../FacetKit")` if the two projects are siblings. Adding the GitHub URL alone skips the local Core preparation step.

## Next steps

[Run the sample](../Sample/README.md) with a local model or [embed a SwiftUI view](SwiftUI.md) in your app.

[All guides](../README.md#documentation)
