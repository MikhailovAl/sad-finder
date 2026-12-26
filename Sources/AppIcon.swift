import AppKit

/// Draws the app's own icon: a plain sad face that is not based on Finder.
enum AppIcon {
    static func render() -> NSBitmapImageRep {
        Bitmap.draw {
            let top = NSColor(red: 0.42, green: 0.47, blue: 0.60, alpha: 1)
            let bottom = NSColor(red: 0.20, green: 0.23, blue: 0.34, alpha: 1)
            let square = NSRect(x: 100, y: 100, width: 824, height: 824)
            NSGradient(starting: top, ending: bottom)!
                .draw(in: NSBezierPath(roundedRect: square, xRadius: 185, yRadius: 185), angle: -90)

            NSColor.white.set()
            for x in [360.0, 664.0] {
                NSBezierPath(ovalIn: NSRect(x: x - 38, y: 560, width: 76, height: 110)).fill()
            }
            let mouth = NSBezierPath()
            mouth.lineWidth = 44
            mouth.lineCapStyle = .round
            mouth.appendArc(withCenter: NSPoint(x: 512, y: 210), radius: 220, startAngle: 40, endAngle: 140)
            mouth.stroke()

            NSColor(red: 0.45, green: 0.80, blue: 1, alpha: 1).set()
            let tip = NSPoint(x: 700, y: 545)
            let base = NSPoint(x: 700, y: 415)
            let tear = NSBezierPath()
            tear.move(to: tip)
            tear.curve(
                to: base, controlPoint1: NSPoint(x: 780, y: 440), controlPoint2: NSPoint(x: 745, y: 415))
            tear.curve(
                to: tip, controlPoint1: NSPoint(x: 655, y: 415), controlPoint2: NSPoint(x: 620, y: 440))
            tear.fill()
        }
    }
}
