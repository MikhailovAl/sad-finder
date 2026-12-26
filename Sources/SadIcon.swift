import AppKit

/// A 1024 × 1024 RGBA canvas.
enum Bitmap {
    static let size = 1024

    static func draw(_ drawing: () -> Void) -> NSBitmapImageRep {
        let bitmap = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: size, pixelsHigh: size, bitsPerSample: 8, samplesPerPixel: 4,
            hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: size * 4, bitsPerPixel: 32)!
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
        drawing()
        NSGraphicsContext.current?.flushGraphics()
        NSGraphicsContext.restoreGraphicsState()
        return bitmap
    }
}

/// Turns the smile of this Mac's own Finder icon upside down, so no Apple artwork ships with the app.
enum SadIcon {
    // The smile in the macOS 26 icon is an arc through (267, 646), (497.5, 743) and (728, 646).
    // y grows downwards.
    private static let centerX = 497.5
    private static let halfWidth = 230.5
    private static let cornerY = 646.0
    private static let bottomY = 743.0
    private static let radius: Double = {
        let height = bottomY - cornerY
        return (halfWidth * halfWidth + height * height) / (2 * height)
    }()
    private static let centerY = bottomY - radius
    private static let strokeRadius = 14.5
    private static let mouthColumns = 225..<770
    private static let mouthRows = 600..<800

    /// Returns nil when the Finder icon has no smile in the expected place.
    static func render() -> NSBitmapImageRep? {
        let finder = NSWorkspace.shared.icon(forFile: "/System/Library/CoreServices/Finder.app")
        let canvas = NSRect(x: 0, y: 0, width: Bitmap.size, height: Bitmap.size)
        let original = Bitmap.draw { finder.draw(in: canvas) }
        let result = Bitmap.draw { finder.draw(in: canvas) }
        guard let source = original.bitmapData, let target = result.bitmapData, hasSmile(source) else { return nil }

        eraseSmile(from: source, to: target)
        drawFrown(from: source, to: target)
        return result
    }

    private static func offset(_ x: Int, _ y: Int, _ channel: Int) -> Int {
        (y * Bitmap.size + x) * 4 + channel
    }

    /// The smile must stand out from the pixels just above it at both corners and at the bottom.
    private static func hasSmile(_ source: UnsafeMutablePointer<UInt8>) -> Bool {
        func brightness(_ x: Int, _ y: Int) -> Int {
            (0..<3).reduce(0) { $0 + Int(source[offset(x, y, $1)]) }
        }
        return [(267, 646), (497, 743), (728, 646)].allSatisfy { x, y in
            abs(brightness(x, y) - brightness(x, y - 50)) > 100
        }
    }

    /// Replaces the smile in every column with a blend of the colors above and below it.
    private static func eraseSmile(from source: UnsafeMutablePointer<UInt8>, to target: UnsafeMutablePointer<UInt8>) {
        for x in mouthColumns {
            let dx = min(abs(Double(x) - centerX), halfWidth)
            let smileY = Int(centerY + sqrt(radius * radius - dx * dx))
            let top = smileY - 48
            let bottom = smileY + 52
            for y in top...bottom {
                let mix = Double(y - top) / Double(bottom - top)
                for channel in 0..<3 {
                    let above = Double(source[offset(x, top, channel)])
                    let below = Double(source[offset(x, bottom, channel)])
                    target[offset(x, y, channel)] = UInt8(above * (1 - mix) + below * mix)
                }
            }
        }
    }

    /// Copies the smile's own pixels back, mirrored top to bottom.
    private static func drawFrown(from source: UnsafeMutablePointer<UInt8>, to target: UnsafeMutablePointer<UInt8>) {
        for y in mouthRows {
            let mirroredY = Int(cornerY + bottomY) - y
            for x in mouthColumns {
                let alpha = max(0, min(1, strokeRadius - distanceToSmile(Double(x), Double(mirroredY))))
                guard alpha > 0 else { continue }
                for channel in 0..<3 {
                    let smile = Double(source[offset(x, mirroredY, channel)])
                    let background = Double(target[offset(x, y, channel)])
                    target[offset(x, y, channel)] = UInt8(smile * alpha + background * (1 - alpha))
                }
            }
        }
    }

    private static func distanceToSmile(_ x: Double, _ y: Double) -> Double {
        if abs(atan2(x - centerX, y - centerY)) <= asin(halfWidth / radius) {
            return abs(hypot(x - centerX, y - centerY) - radius)
        }
        return min(
            hypot(x - (centerX - halfWidth), y - cornerY),
            hypot(x - (centerX + halfWidth), y - cornerY))
    }
}
