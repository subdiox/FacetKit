// Run with swift Scripts/Icon.swift from the package root. No third-party inputs.
import AppKit

let assets = URL(fileURLWithPath: "Sample/Assets.xcassets", isDirectory: true)
let icons = assets.appending(path: "AppIcon.appiconset")
let space = CGColorSpace(name: CGColorSpace.sRGB)!
func color(_ hex: Int) -> CGColor {
    CGColor(colorSpace: space, components: [16, 8, 0].map {
        CGFloat((hex >> $0) & 255) / 255
    } + [1])!
}

func render(_ pixels: Int, to url: URL, inset: CGFloat? = nil) throws {
    let info: CGImageAlphaInfo = inset == nil ? .noneSkipLast : .premultipliedLast
    let c = CGContext(data: nil, width: pixels, height: pixels, bitsPerComponent: 8,
                      bytesPerRow: 0, space: space, bitmapInfo: info.rawValue)!
    let scale = CGFloat(pixels) / 1024
    c.translateBy(x: 0, y: CGFloat(pixels))
    c.scaleBy(x: scale, y: -scale)
    if let margin = inset {
        c.translateBy(x: margin, y: margin)
        c.scaleBy(x: 1 - margin / 512, y: 1 - margin / 512)
        c.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: 1024, height: 1024),
                         cornerWidth: 228, cornerHeight: 228, transform: nil))
        c.clip()
    }
    func gradient(_ colors: [Int], _ a: CGPoint, _ b: CGPoint) {
        let g = CGGradient(colorsSpace: space, colors: colors.map(color) as CFArray, locations: nil)!
        c.drawLinearGradient(g, start: a, end: b, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    }
    gradient([0x9280ff, 0x5740eb, 0x282097], .init(x: 240, y: 0), .init(x: 820, y: 1024))
    func face(_ colors: [Int], _ vertices: (Int, Int)...) {
        let points = vertices.map { CGPoint(x: $0.0, y: $0.1) }
        c.saveGState()
        c.addLines(between: points)
        c.closePath()
        c.clip()
        gradient(colors, points[0], points[2])
        c.restoreGState()
    }
    // Folded diamond. The gap below the upper arm defines the F.
    face([0xb9e4ff, 0x82caff], (512,128),(896,512),(762,646),(512,396),(262,646),(128,512))
    face([0xffffff, 0xe1f6ff], (512,128),(512,396),(262,646),(128,512))
    face([0xadfaff, 0x43cbff], (128,512),(262,378),(646,762),(512,896))
    face([0xffffff, 0xc2f9ff], (304,688),(508,484),(642,618),(438,822))
    face([0xfbecff, 0xd2b2ff], (512,896),(512,748),(572,688),(646,762))
    let bitmap = NSBitmapImageRep(cgImage: c.makeImage()!)
    try bitmap.representation(using: .png, properties: [:])!.write(to: url)
}

let metadata: [String: Any] = ["version": 1, "author": "xcode"]
func write(_ object: [String: Any], in folder: URL) throws {
    let data = try JSONSerialization.data(withJSONObject: object, options: [.prettyPrinted, .sortedKeys])
    try data.write(to: folder.appending(path: "Contents.json"))
}
try FileManager.default.createDirectory(at: icons, withIntermediateDirectories: true)
try write(["info": metadata], in: assets)
try render(512, to: URL(fileURLWithPath: "Media/FacetKit.png"), inset: 0)
try render(1024, to: icons.appending(path: "iOS.png"))
var entries = [["idiom":"universal", "platform":"ios", "size":"1024x1024", "filename":"iOS.png"]]
for size in [16, 32, 128, 256, 512] {
    for density in [1, 2] {
        let pixels = size * density
        let file = "Mac-\(pixels).png"
        try render(pixels, to: icons.appending(path: file), inset: 100)
        entries.append(["idiom":"mac","size":"\(size)x\(size)","scale":"\(density)x","filename":file])
    }
}
try write(["images":entries, "info":metadata], in: icons)
