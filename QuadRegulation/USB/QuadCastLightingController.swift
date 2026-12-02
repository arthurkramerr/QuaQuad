import Foundation
import IOKit
import IOKit.hid
import IOUSBHost
import Observation

/// Controlador de iluminação LED para HyperX QuadCast 2 (0x09AF, monocromático vermelho via protocolo 0x04 0xF2)
/// e HyperX QuadCast 2 S (0x02B5, RGB completo via UniversalProtocol).
@MainActor
@Observable
final class QuadCastLightingController {
    static let vendorID: Int = 0x03F0
    static let quadCast2ControllerPID: Int = 0x09AF
    static let quadCast2SControllerPID: Int = 0x02B5

    // Hardware detection state
    private(set) var isControllerConnected: Bool = false
    private(set) var controllerPID: Int? = nil
    private(set) var capability: LightingCapability = .monochromeRed
    private(set) var transportDescription: String = "Não detectado"
    private(set) var lastStatusMessage: String? = nil

    // Lighting configuration state
    var isLightEnabled: Bool = true
    var brightness: Int = 100
    var mode: LightingMode = .solid
    var effectSpeed: Int = 50
    var selectedColor: RGBColor = .hyperXRed

    /// Cor efetiva exibida e enviada ao microfone (travada em vermelho no QuadCast 2 monocromático)
    var effectiveColor: RGBColor {
        capability.supportsCustomColors ? selectedColor : .hyperXRed
    }

    var availableModes: [LightingMode] {
        LightingMode.availableModes(for: capability)
    }

    // USB / HID handles
    private var usbInterface: IOUSBHostInterface?
    private var hidManager: IOHIDManager?
    private var rgbHIDDevice: IOHIDDevice?
    private var brightnessDebounceTask: Task<Void, Never>?
    private var speedDebounceTask: Task<Void, Never>?

    // Continuous direct-display loop for QuadCast 2 (0x09AF requires periodic 0x04 0xF2 refresh)
    private var directDisplayTask: Task<Void, Never>?
    private var hasUserConfiguredLighting: Bool = false
    private var breathingStartDate: Date = Date()

    init() {
        startRGBHIDMonitoring()
        refreshControllerConnection()
    }

    // MARK: - Capability & Connection Detection

    /// Sincroniza a capacidade de LED com base no PID de áudio e re-escaneia o controlador USB de LEDs.
    func syncWithAudioDevice(isConnected: Bool, audioProductID: Int) {
        if !isConnected {
            stopDirectDisplayLoop()
            closeUSBInterface()
            if rgbHIDDevice == nil {
                isControllerConnected = false
                controllerPID = nil
                transportDescription = "Desconectado"
            }
            return
        }

        if audioProductID == 0x0D84 || audioProductID == 0x0FB4 {
            capability = .fullRGB
        } else {
            capability = .monochromeRed
            selectedColor = .hyperXRed
            if !availableModes.contains(mode) {
                mode = .solid
            }
        }

        refreshControllerConnection()
    }

    func refreshControllerConnection() {
        // 1. If QuadCast 2 S RGB HID controller (0x02B5) is already matched, keep it
        if rgbHIDDevice != nil {
            stopDirectDisplayLoop()
            isControllerConnected = true
            controllerPID = Self.quadCast2SControllerPID
            capability = .fullRGB
            transportDescription = "USB HID Output (0x03F0:0x02B5)"
            return
        }

        // 2. Otherwise probe QuadCast 2 monochrome controller (0x09AF, Interface #0) via IOUSBHost
        closeUSBInterface()
        if let iface = openQuadCast2ControllerInterface() {
            usbInterface = iface
            isControllerConnected = true
            controllerPID = Self.quadCast2ControllerPID
            capability = .monochromeRed
            selectedColor = .hyperXRed
            if !availableModes.contains(mode) {
                mode = .solid
            }
            transportDescription = "USB Feature 0x04/0xF2 (0x03F0:0x09AF)"
            lastStatusMessage = nil
            if hasUserConfiguredLighting {
                ensureDirectDisplayLoopRunning()
            }
        } else {
            stopDirectDisplayLoop()
            isControllerConnected = false
            controllerPID = nil
            transportDescription = "Controlador LED não encontrado"
        }
    }

    // MARK: - User Actions

    func setLightEnabled(_ enabled: Bool) {
        isLightEnabled = enabled
        hasUserConfiguredLighting = true
        if enabled && mode == .off {
            mode = .solid
        }

        if rgbHIDDevice != nil {
            sendRGBPacket(UniversalProtocol.makeSetLightEnable(enabled), description: "LED \(enabled ? "Ligado" : "Desligado")")
            if enabled {
                sendRGBPacket(UniversalProtocol.makeSetBrightness(percent: brightness), description: "Brilho \(brightness)%")
                sendRGBPacket(
                    UniversalProtocol.makePresetModeSetup(mode: mode, color: effectiveColor, speed: UInt16(effectSpeed)),
                    description: "Modo \(mode.displayName)"
                )
            }
        } else {
            ensureDirectDisplayLoopRunning()
            sendQuadCast2CurrentFrame(statusLabel: enabled ? "LED Ligado (\(brightness)%)" : "LED Desligado")
        }
    }

    func setBrightness(_ percent: Int, immediate: Bool = false) {
        let clamped = min(max(percent, 0), 100)
        brightness = clamped
        hasUserConfiguredLighting = true

        if clamped > 0 && !isLightEnabled {
            isLightEnabled = true
            if mode == .off { mode = .solid }
        }

        if rgbHIDDevice != nil {
            brightnessDebounceTask?.cancel()
            if immediate {
                sendRGBPacket(UniversalProtocol.makeSetBrightness(percent: clamped), description: "Brilho \(clamped)%")
            } else {
                brightnessDebounceTask = Task {
                    try? await Task.sleep(for: .milliseconds(45))
                    guard !Task.isCancelled else { return }
                    sendRGBPacket(UniversalProtocol.makeSetBrightness(percent: clamped), description: "Brilho \(clamped)%")
                }
            }
        } else {
            ensureDirectDisplayLoopRunning()
            if immediate {
                sendQuadCast2CurrentFrame(statusLabel: "Brilho \(clamped)%")
            }
        }
    }

    func setMode(_ newMode: LightingMode) {
        guard availableModes.contains(newMode) else { return }
        mode = newMode
        hasUserConfiguredLighting = true
        breathingStartDate = Date()

        if newMode == .off {
            isLightEnabled = false
        } else {
            isLightEnabled = true
        }

        if rgbHIDDevice != nil {
            if newMode == .off {
                sendRGBPacket(UniversalProtocol.makeSetLightEnable(false), description: "LED Desligado")
            } else {
                sendRGBPacket(UniversalProtocol.makeSetLightEnable(true), description: "LED Ligado")
                sendRGBPacket(
                    UniversalProtocol.makePresetModeSetup(mode: newMode, color: effectiveColor, speed: UInt16(effectSpeed)),
                    description: "Modo \(newMode.displayName)"
                )
            }
        } else {
            ensureDirectDisplayLoopRunning()
            sendQuadCast2CurrentFrame(statusLabel: "Modo \(newMode.displayName)")
        }
    }

    func setColor(_ color: RGBColor) {
        guard capability.supportsCustomColors else {
            selectedColor = .hyperXRed
            return
        }
        selectedColor = color
        hasUserConfiguredLighting = true
        if !isLightEnabled {
            isLightEnabled = true
        }
        let targetMode = (mode == .off) ? .solid : mode
        mode = targetMode

        if rgbHIDDevice != nil {
            sendRGBPacket(UniversalProtocol.makeSetLightEnable(true), description: "LED Ligado")
            sendRGBPacket(
                UniversalProtocol.makePresetModeSetup(mode: targetMode, color: effectiveColor, speed: UInt16(effectSpeed)),
                description: "Cor \(effectiveColor.hexString)"
            )
        }
    }

    func setEffectSpeed(_ speed: Int) {
        let clamped = min(max(speed, 1), 100)
        effectSpeed = clamped
        hasUserConfiguredLighting = true

        if rgbHIDDevice != nil {
            speedDebounceTask?.cancel()
            speedDebounceTask = Task {
                try? await Task.sleep(for: .milliseconds(60))
                guard !Task.isCancelled else { return }
                guard isLightEnabled, mode != .off else { return }
                sendRGBPacket(
                    UniversalProtocol.makePresetModeSetup(mode: mode, color: effectiveColor, speed: UInt16(clamped)),
                    description: "Velocidade \(clamped)%"
                )
            }
        } else {
            ensureDirectDisplayLoopRunning()
        }
    }

    // MARK: - QuadCast 2 (0x09AF) Direct Display Loop (0x04 0xF2 + 0x81)

    private func ensureDirectDisplayLoopRunning() {
        guard rgbHIDDevice == nil else { return }
        guard directDisplayTask == nil else { return }

        directDisplayTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                self.sendQuadCast2CurrentFrame(statusLabel: nil)
                try? await Task.sleep(for: .milliseconds(55))
            }
        }
    }

    private func stopDirectDisplayLoop() {
        directDisplayTask?.cancel()
        directDisplayTask = nil
    }

    private func computeCurrentQuadCast2FrameColor() -> RGBColor {
        guard isLightEnabled, mode != .off, brightness > 0 else {
            return RGBColor(r: 0, g: 0, b: 0)
        }

        let baseLevel = Double(brightness) / 100.0
        let level: Double
        if mode == .breathing {
            let freq = 0.25 + (Double(effectSpeed) / 100.0) * 1.15
            let elapsed = Date().timeIntervalSince(breathingStartDate)
            let wave = 0.5 + 0.5 * sin(elapsed * freq * 2.0 * .pi)
            level = baseLevel * (0.08 + 0.92 * wave)
        } else {
            level = baseLevel
        }

        let r = UInt8(clamping: Int((level * 255.0).rounded()))
        return RGBColor(r: r, g: 0, b: 0)
    }

    private func sendQuadCast2CurrentFrame(statusLabel: String?) {
        if usbInterface == nil {
            usbInterface = openQuadCast2ControllerInterface()
            if usbInterface != nil {
                isControllerConnected = true
                controllerPID = Self.quadCast2ControllerPID
                transportDescription = "USB Feature 0x04/0xF2 (0x03F0:0x09AF)"
            }
        }

        guard let iface = usbInterface else {
            lastStatusMessage = "Controlador LED USB (0x09AF) não disponível"
            return
        }

        let header = UniversalProtocol.makeQuadCast2DisplayHeader()
        let frameColor = computeCurrentQuadCast2FrameColor()
        let dataPacket = UniversalProtocol.makeQuadCast2DisplayFrame(upper: frameColor, lower: frameColor)

        do {
            try sendFeatureReport(iface: iface, packet: header)
            try sendFeatureReport(iface: iface, packet: dataPacket)
            if let statusLabel {
                lastStatusMessage = "Aplicado no hardware: \(statusLabel)"
            }
        } catch {
            lastStatusMessage = "Erro USB LED (0x09AF): \(error.localizedDescription)"
            closeUSBInterface()
        }
    }

    private func sendFeatureReport(iface: IOUSBHostInterface, packet: [UInt8]) throws {
        let txData = NSMutableData(bytes: packet, length: packet.count)
        let req = IOUSBDeviceRequest(
            bmRequestType: 0x21, // Host-to-Device | Class | Interface
            bRequest: 0x09,      // HID SET_REPORT
            wValue: 0x0300,      // Feature Report, ID 0
            wIndex: 0x0000,      // Interface #0
            wLength: UInt16(packet.count)
        )
        var sent: Int = 0
        try iface.__send(req, data: txData, bytesTransferred: &sent, completionTimeout: 1.0)
    }

    // MARK: - QuadCast 2 S (0x02B5) HID Output Transport

    private func sendRGBPacket(_ packet: [UInt8], description: String) {
        guard let dev = rgbHIDDevice else { return }
        let kr = packet.withUnsafeBufferPointer { ptr in
            IOHIDDeviceSetReport(dev, kIOHIDReportTypeOutput, CFIndex(packet[0]), ptr.baseAddress!, packet.count)
        }
        if kr == kIOReturnSuccess {
            lastStatusMessage = "Enviado: \(description)"
        } else {
            lastStatusMessage = String(format: "Erro HID ao enviar %@ (0x%08X)", description, UInt32(bitPattern: kr))
        }
    }

    private func openQuadCast2ControllerInterface() -> IOUSBHostInterface? {
        guard let cfMatch = IOServiceMatching(kIOUSBHostDeviceClassName) else { return nil }
        let matching = cfMatch as NSMutableDictionary
        matching["idVendor"] = Self.vendorID
        matching["idProduct"] = Self.quadCast2ControllerPID

        var iter: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iter) == KERN_SUCCESS else {
            return nil
        }
        defer { IOObjectRelease(iter) }

        let devSvc = IOIteratorNext(iter)
        guard devSvc != 0 else { return nil }
        defer { IOObjectRelease(devSvc) }

        var childIter: io_iterator_t = 0
        guard IORegistryEntryGetChildIterator(devSvc, kIOServicePlane, &childIter) == KERN_SUCCESS else {
            return nil
        }
        defer { IOObjectRelease(childIter) }

        var child = IOIteratorNext(childIter)
        while child != 0 {
            defer {
                IOObjectRelease(child)
                child = IOIteratorNext(childIter)
            }
            if IOObjectConformsTo(child, kIOUSBHostInterfaceClassName) != 0,
               let bIfc = IORegistryEntryCreateCFProperty(child, "bInterfaceNumber" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? Int,
               bIfc == 0 {
                if let iface = try? IOUSBHostInterface(__ioService: child, options: [], queue: nil, interestHandler: nil) {
                    return iface
                }
            }
        }
        return nil
    }

    private func closeUSBInterface() {
        usbInterface?.destroy()
        usbInterface = nil
    }

    private func startRGBHIDMonitoring() {
        let mgr = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let criteria: [String: Any] = [
            kIOHIDVendorIDKey as String: Self.vendorID,
            kIOHIDProductIDKey as String: Self.quadCast2SControllerPID
        ]
        IOHIDManagerSetDeviceMatching(mgr, criteria as CFDictionary)

        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterDeviceMatchingCallback(mgr, { ctx, _, _, device in
            guard let ctx else { return }
            let this = Unmanaged<QuadCastLightingController>.fromOpaque(ctx).takeUnretainedValue()
            Task { @MainActor in
                let maxOut = (IOHIDDeviceGetProperty(device, kIOHIDMaxOutputReportSizeKey as CFString) as? NSNumber)?.intValue ?? 0
                guard maxOut >= UniversalProtocol.packetSize else { return }
                this.stopDirectDisplayLoop()
                this.rgbHIDDevice = device
                this.isControllerConnected = true
                this.controllerPID = QuadCastLightingController.quadCast2SControllerPID
                this.capability = .fullRGB
                this.transportDescription = "USB HID Output (0x03F0:0x02B5)"
            }
        }, context)

        IOHIDManagerRegisterDeviceRemovalCallback(mgr, { ctx, _, _, device in
            guard let ctx else { return }
            let this = Unmanaged<QuadCastLightingController>.fromOpaque(ctx).takeUnretainedValue()
            Task { @MainActor in
                if let current = this.rgbHIDDevice, CFEqual(current, device) {
                    this.rgbHIDDevice = nil
                    this.refreshControllerConnection()
                }
            }
        }, context)

        IOHIDManagerScheduleWithRunLoop(mgr, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        IOHIDManagerOpen(mgr, IOOptionBits(kIOHIDOptionsTypeNone))
        hidManager = mgr
    }
}
