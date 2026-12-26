import AppKit

let arguments = CommandLine.arguments
if arguments.count == 3, arguments[1] == "--render-app-icon" {
    // Used by build.sh to make the .icns file.
    let png = AppIcon.render().representation(using: .png, properties: [:])!
    try png.write(to: URL(fileURLWithPath: arguments[2]))
    exit(0)
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
