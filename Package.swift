// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FacetKit",
    platforms: [.macOS("14.0"), .iOS("16.0")],
    products: [.library(name: "FacetKit", targets: ["FacetKit"])],
    targets: [
        .binaryTarget(name: "FKCore", path: "Vendor/FKCore.xcframework"),
        .target(name: "FKNative", dependencies: ["FKCore"], linkerSettings: [
            .linkedFramework("MetalKit"), .linkedFramework("QuartzCore")
        ]),
        .target(name: "FacetKit", dependencies: ["FKNative"]),
        .testTarget(name: "FacetKitTests", dependencies: ["FacetKit"])
    ],
    swiftLanguageModes: [.v6],
    cxxLanguageStandard: .cxx17
)
