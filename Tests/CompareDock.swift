import AppKit

// Compares the left end of the Dock, where Finder is, on two screenshots.
// Usage: compare a.png b.png same|different
let arguments = CommandLine.arguments
let images = arguments[1...2].map { NSBitmapImageRep(data: try! Data(contentsOf: URL(fileURLWithPath: $0)))! }
let (a, b) = (images[0], images[1])
var changed = 0
for y in (a.pixelsHigh * 9 / 10)..<a.pixelsHigh {
    for x in 0..<(a.pixelsWide / 5) {
        let (p, q) = (a.colorAt(x: x, y: y)!, b.colorAt(x: x, y: y)!)
        let difference =
            abs(p.redComponent - q.redComponent) + abs(p.greenComponent - q.greenComponent)
            + abs(p.blueComponent - q.blueComponent)
        if difference > 0.3 { changed += 1 }
    }
}
print("\(changed) pixels changed, expected: \(arguments[3])")
exit((changed > 40) == (arguments[3] == "different") ? 0 : 1)
