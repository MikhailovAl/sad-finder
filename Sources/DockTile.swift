import AppKit

/// Changes the Dock icon of another running app.
///
/// When an app changes its own Dock icon, AppKit sends the Dock a Mach message with a bitmap and the app's
/// process serial number. This sends the same message with the number of another app. The message is not
/// documented by Apple. macOS 15 and later versions expect different bitmaps, see `BitmapFormat`.
enum DockTile {
    private static let setBitmapMessage: Int32 = 96539
    private static let removeBitmapMessage: Int32 = 96540
    private static let timeout: mach_msg_timeout_t = 2000

    /// The bitmap that AppKit itself sends on this version of macOS.
    private struct BitmapFormat {
        let bitsPerComponent: Int
        let colorSpace: CGColorSpace
        let bitmapInfo: UInt32
        /// macOS 26 added an argument that says the image already looks like a system icon.
        let hasIconServicesFlag: Bool

        static var current: BitmapFormat {
            if #available(macOS 26, *) {
                // Half-float RGBA, premultiplied alpha, little-endian.
                BitmapFormat(
                    bitsPerComponent: 16, colorSpace: CGColorSpace(name: CGColorSpace.extendedDisplayP3)!,
                    bitmapInfo: 0x1101, hasIconServicesFlag: true)
            } else {
                // 8-bit BGRA, premultiplied alpha.
                BitmapFormat(
                    bitsPerComponent: 8, colorSpace: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: 0x2002, hasIconServicesFlag: false)
            }
        }
    }

    static func setImage(_ image: CGImage, of pid: pid_t) -> Bool {
        let format = BitmapFormat.current
        let size = 256
        let bytesPerRow = size * 4 * format.bitsPerComponent / 8
        let byteCount = UInt32(bytesPerRow * size)
        guard let serialNumber = processSerialNumber(of: pid),
            let context = CGContext(
                data: nil, width: size, height: size, bitsPerComponent: format.bitsPerComponent,
                bytesPerRow: bytesPerRow, space: format.colorSpace, bitmapInfo: format.bitmapInfo),
            let pixels = context.data
        else { return false }
        context.interpolationQuality = .high
        context.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))

        var arguments = [UInt32(size), UInt32(bytesPerRow), format.bitmapInfo, byteCount]
        if format.hasIconServicesFlag { arguments.insert(1, at: 0) }

        return withExtendedLifetime(context) {
            send(setBitmapMessage, byteCount: 60 + arguments.count * 4, hasMemory: true) { message in
                // One out-of-line memory descriptor: the pixels.
                message.storeBytes(of: 1, toByteOffset: 24, as: UInt32.self)
                message.storeBytes(of: UInt64(UInt(bitPattern: pixels)), toByteOffset: 28, as: UInt64.self)
                message.storeBytes(of: UInt32(MACH_MSG_OOL_DESCRIPTOR) << 24, toByteOffset: 36, as: UInt32.self)
                message.storeBytes(of: byteCount, toByteOffset: 40, as: UInt32.self)
                // The arguments.
                message.storeBytes(of: NDR_record, toByteOffset: 44, as: NDR_record_t.self)
                message.storeBytes(of: serialNumber, toByteOffset: 52, as: UInt64.self)
                for (index, argument) in arguments.enumerated() {
                    message.storeBytes(of: argument, toByteOffset: 60 + index * 4, as: UInt32.self)
                }
            }
        }
    }

    @discardableResult
    static func restoreImage(of pid: pid_t) -> Bool {
        guard let serialNumber = processSerialNumber(of: pid) else { return false }
        return send(removeBitmapMessage, byteCount: 40, hasMemory: false) { message in
            message.storeBytes(of: NDR_record, toByteOffset: 24, as: NDR_record_t.self)
            message.storeBytes(of: serialNumber, toByteOffset: 32, as: UInt64.self)
        }
    }

    // MARK: - Mach messaging

    private static func send(
        _ id: Int32, byteCount: Int, hasMemory: Bool, fillBody: (UnsafeMutableRawPointer) -> Void
    ) -> Bool {
        guard let port = dockPort() else { return false }
        defer { mach_port_deallocate(mach_task_self_, port) }

        let message = UnsafeMutableRawPointer.allocate(byteCount: byteCount, alignment: 8)
        defer { message.deallocate() }
        message.initializeMemory(as: UInt8.self, repeating: 0, count: byteCount)

        let copySend = UInt32(MACH_MSG_TYPE_COPY_SEND)
        let header = message.assumingMemoryBound(to: mach_msg_header_t.self)
        header.pointee.msgh_bits = hasMemory ? copySend | 0x8000_0000 : copySend  // MACH_MSGH_BITS_COMPLEX
        header.pointee.msgh_remote_port = port
        header.pointee.msgh_id = id
        fillBody(message)

        let pixels = hasMemory ? message.loadUnaligned(fromByteOffset: 28, as: UInt64.self) : 0
        let result = mach_msg(
            header, MACH_SEND_MSG | MACH_SEND_TIMEOUT, mach_msg_size_t(byteCount), 0, 0, timeout, 0)
        if result == MACH_SEND_TIMED_OUT, hasMemory {
            // The kernel hands the unsent memory back as a copy. Free it.
            let returned = message.loadUnaligned(fromByteOffset: 28, as: UInt64.self)
            if returned != pixels {
                let length = message.load(fromByteOffset: 40, as: UInt32.self)
                vm_deallocate(mach_task_self_, vm_address_t(returned), vm_size_t(length))
            }
        }
        return result == KERN_SUCCESS
    }

    // MARK: - Functions that Swift does not expose

    private static func dockPort() -> mach_port_t? {
        typealias LookUp = @convention(c) (
            mach_port_t, UnsafePointer<CChar>, UnsafeMutablePointer<mach_port_t>
        ) -> kern_return_t
        var bootstrap: mach_port_t = 0
        guard let lookUp = function("bootstrap_look_up", as: LookUp.self),
            task_get_special_port(mach_task_self_, TASK_BOOTSTRAP_PORT, &bootstrap) == KERN_SUCCESS
        else { return nil }
        defer { mach_port_deallocate(mach_task_self_, bootstrap) }

        var port: mach_port_t = 0
        return lookUp(bootstrap, "com.apple.dock.server", &port) == KERN_SUCCESS ? port : nil
    }

    private static func processSerialNumber(of pid: pid_t) -> UInt64? {
        typealias GetProcess = @convention(c) (pid_t, UnsafeMutablePointer<UInt64>) -> OSStatus
        var serialNumber: UInt64 = 0
        guard let getProcess = function("GetProcessForPID", as: GetProcess.self),
            getProcess(pid, &serialNumber) == noErr
        else { return nil }
        return serialNumber
    }

    private static func function<T>(_ name: String, as type: T.Type) -> T? {
        let defaultHandle = UnsafeMutableRawPointer(bitPattern: -2)  // RTLD_DEFAULT
        return dlsym(defaultHandle, name).map { unsafeBitCast($0, to: type) }
    }
}
