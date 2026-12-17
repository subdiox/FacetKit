// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "FacetKit",
    platforms: [.macOS("15.7"), .iOS("26.2")],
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
