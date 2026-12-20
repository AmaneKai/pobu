// Builds Bundle/Pobu.icns from docs/logo.png. Run from the project root:
//   swift tools/make-icon.swift
import AppKit

let source = NSBitmapImageRep(data: try Data(contentsOf: URL(fileURLWithPath: "docs/logo.png")))!
let art = source.cgImage!

// The art is drawn in square blocks of this many pixels.
let block = 16

// Find the drawing, so it can be centered.
var minX = source.pixelsWide
var minY = source.pixelsHigh
var maxX = 0
var maxY = 0
for y in 0..<source.pixelsHigh {
    for x in 0..<source.pixelsWide where (source.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.05 {
        (minX, minY, maxX, maxY) = (min(minX, x), min(minY, y), max(maxX, x), max(maxY, y))
    }
}
let crop = CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
print("drawing:", crop)

func context(_ width: Int, _ height: Int) -> CGContext {
    let context = CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    context.interpolationQuality = .none
    return context
}

// One block becomes one pixel.
let width = Int(crop.width) / block
let height = Int(crop.height) / block
let pixels = context(width, height)
pixels.draw(art.cropping(to: crop)!, in: CGRect(x: 0, y: 0, width: width, height: height))
let bubble = pixels.makeImage()!

let background = CGColor(srgbRed: 0x12 / 255, green: 0x18 / 255, blue: 0x24 / 255, alpha: 1)

func icon(_ size: Int) -> CGImage {
    let canvas = context(size, size)
    let full = CGFloat(size)

    // Large icons leave the usual macOS margin. Small ones need every pixel.
    let tile = size > 32 ? full * 824 / 1024 : full
    let edge = (full - tile) / 2
    canvas.setFillColor(background)
    canvas.addPath(
        CGPath(
            roundedRect: CGRect(x: edge, y: edge, width: tile, height: tile),
            cornerWidth: tile * 0.225, cornerHeight: tile * 0.225, transform: nil))
    canvas.fillPath()

    // A whole number of pixels per block keeps the edges hard.
    let scale = size > 32 ? max(1, Int((full * 0.6 / CGFloat(width)).rounded())) : size / 16
    canvas.draw(
        bubble,
        in: CGRect(
            x: (size - width * scale) / 2, y: (size - height * scale) / 2,
            width: width * scale, height: height * scale))
    return canvas.makeImage()!
}

let set = URL(fileURLWithPath: ".build/Pobu.iconset")
try? FileManager.default.removeItem(at: set)
try FileManager.default.createDirectory(at: set, withIntermediateDirectories: true)
for points in [16, 32, 128, 256, 512] {
    for scale in [1, 2] {
        let size = points * scale
        let suffix = scale == 2 ? "@2x" : ""
        let png = NSBitmapImageRep(cgImage: icon(size))
            .representation(using: .png, properties: [:])!
        try png.write(to: set.appendingPathComponent("icon_\(points)x\(points)\(suffix).png"))
    }
}

let iconutil = Process()
iconutil.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
iconutil.arguments = ["-c", "icns", set.path, "-o", "Bundle/Pobu.icns"]
try iconutil.run()
iconutil.waitUntilExit()
exit(iconutil.terminationStatus)
