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

/// The curve of a Finder smile on a 1024 × 1024 icon. y grows downwards.
struct Smile {
    let centerX: Double
    let halfWidth: Double
    let cornerY: Double
    let bottomY: Double
    /// How far below the curve the smile and its shadow reach.
    let reachBelow: Int
    /// Where the edge of the white half of the face is at a given height. Nil when the edge is vertical.
    let faceEdge: ((Double) -> Double)?
    private let points: [CGPoint]

    /// macOS 15
    static let sequoia = Smile(centerX: 512, halfWidth: 238, cornerY: 656.5, controlX: 148, controlDepth: 130)
    /// macOS 26
    static let tahoe = Smile(centerX: 497.5, halfWidth: 230.5, cornerY: 646, controlX: 104, controlDepth: 129.3)
    /// macOS 27
    static let goldenGate = Smile(
        centerX: 497.75, halfWidth: 215.2, cornerY: 652.4, controlX: 91.4, controlDepth: 106.4, reachBelow: 80,
        faceEdge: { y in
            let t = (y - 684) / 104
            return 524 + 11.4 * t + 10.6 * t * t
        })

    static let all = [tahoe, sequoia, goldenGate]

    /// A symmetric cubic Bézier curve from corner to corner.
    private init(
        centerX: Double, halfWidth: Double, cornerY: Double, controlX: Double, controlDepth: Double,
        reachBelow: Int = 52, faceEdge: ((Double) -> Double)? = nil
    ) {
        self.reachBelow = reachBelow
        self.faceEdge = faceEdge
        self.centerX = centerX
        self.halfWidth = halfWidth
        self.cornerY = cornerY
        bottomY = cornerY + 0.75 * controlDepth
        points = (0...100).map { step in
            let t = Double(step) / 100
            let u = 1 - t
            return CGPoint(
                x: centerX + halfWidth * (t * t * t - u * u * u) + controlX * 3 * u * t * (t - u),
                y: cornerY + controlDepth * 3 * u * t)
        }
    }

    /// The height of the curve in a column, or of the nearest corner outside it.
    func y(atX x: Double) -> Double {
        guard let next = points.firstIndex(where: { $0.x >= x }), next > 0 else { return cornerY }
        let (a, b) = (points[next - 1], points[next])
        return a.y + (b.y - a.y) * (x - a.x) / (b.x - a.x)
    }

    func distance(toX x: Double, y: Double) -> Double {
        var shortest = Double.infinity
        for (a, b) in zip(points, points.dropFirst()) {
            let (dx, dy) = (b.x - a.x, b.y - a.y)
            let along = max(0, min(1, ((x - a.x) * dx + (y - a.y) * dy) / (dx * dx + dy * dy)))
            shortest = min(shortest, hypot(x - a.x - along * dx, y - a.y - along * dy))
        }
        return shortest
    }
}

/// Turns the smile of this Mac's own Finder icon upside down, so no Apple artwork ships with the app.
enum SadIcon {
    private static let strokeRadius = 14.5
    private static let margin = 42.0

    /// Returns nil when the Finder icon has no smile in an expected place.
    static func render(finder: NSImage = NSWorkspace.shared.icon(forFile: "/System/Library/CoreServices/Finder.app"))
        -> NSBitmapImageRep?
    {
        let canvas = NSRect(x: 0, y: 0, width: Bitmap.size, height: Bitmap.size)
        let original = Bitmap.draw { finder.draw(in: canvas) }
        let result = Bitmap.draw { finder.draw(in: canvas) }
        guard let source = original.bitmapData, let target = result.bitmapData,
            let smile = Smile.all.first(where: { matches($0, in: source) })
        else { return nil }

        erase(smile, from: source, to: target)
        drawFrown(smile, from: source, to: target)
        return result
    }

    private static func offset(_ x: Int, _ y: Int, _ channel: Int) -> Int {
        (y * Bitmap.size + x) * 4 + channel
    }

    private static func columns(of smile: Smile) -> ClosedRange<Int> {
        Int(smile.centerX - smile.halfWidth - margin)...Int(smile.centerX + smile.halfWidth + margin)
    }

    /// The smile must stand out from the pixels just above it all the way from corner to corner.
    private static func matches(_ smile: Smile, in source: UnsafeMutablePointer<UInt8>) -> Bool {
        func brightness(_ x: Int, _ y: Int) -> Int {
            (0..<3).reduce(0) { $0 + Int(source[offset(x, y, $1)]) }
        }
        return stride(from: -1.0, through: 1.0, by: 0.125).allSatisfy { position in
            let x = smile.centerX + smile.halfWidth * position
            let y = Int(smile.y(atX: x))
            return abs(brightness(Int(x), y) - brightness(Int(x), y - 50)) > 100
        }
    }

    /// Replaces the smile in every column with a blend of the colors above and below it.
    private static func erase(
        _ smile: Smile, from source: UnsafeMutablePointer<UInt8>, to target: UnsafeMutablePointer<UInt8>
    ) {
        for x in columns(of: smile) {
            let y = Int(smile.y(atX: Double(x)))
            let top = y - 48
            let bottom = y + smile.reachBelow
            for y in top...bottom {
                let mix = Double(y - top) / Double(bottom - top)
                let topX = x + slant(of: smile, atX: x, from: y, to: top)
                let bottomX = x + slant(of: smile, atX: x, from: y, to: bottom)
                for channel in 0..<3 {
                    let above = Double(source[offset(topX, top, channel)])
                    let below = Double(source[offset(bottomX, bottom, channel)])
                    target[offset(x, y, channel)] = UInt8(above * (1 - mix) + below * mix)
                }
            }
        }
    }

    /// How far to move sideways between two heights to stay on the same side of the edge of the face.
    /// Fades out away from the edge.
    private static func slant(of smile: Smile, atX x: Int, from y: Int, to otherY: Int) -> Int {
        guard let edge = smile.faceEdge else { return 0 }
        let distance = abs(Double(x) - edge(Double(y)))
        let weight = max(0, min(1, 2 - distance / 50))
        return Int(((edge(Double(otherY)) - edge(Double(y))) * weight).rounded())
    }

    /// Copies the smile's own pixels back, mirrored top to bottom.
    private static func drawFrown(
        _ smile: Smile, from source: UnsafeMutablePointer<UInt8>, to target: UnsafeMutablePointer<UInt8>
    ) {
        for y in Int(smile.cornerY - margin)...Int(smile.bottomY + margin) {
            let mirroredY = Int((smile.cornerY + smile.bottomY).rounded()) - y
            for x in columns(of: smile) {
                let distance = smile.distance(toX: Double(x), y: Double(mirroredY))
                let alpha = max(0, min(1, strokeRadius - distance))
                guard alpha > 0 else { continue }
                for channel in 0..<3 {
                    let mouth = Double(source[offset(x, mirroredY, channel)])
                    let background = Double(target[offset(x, y, channel)])
                    target[offset(x, y, channel)] = UInt8(mouth * alpha + background * (1 - alpha))
                }
            }
        }
    }
}
