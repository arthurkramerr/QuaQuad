import Foundation
import IOKit
import IOKit.hid
import IOUSBHost
import Observation

/// Controlador unificado de iluminação LED para toda a linha HyperX QuadCast:
/// - QuadCast 1 (1ª Gen): LED vermelho fixo por hardware (sem controle USB)
/// - QuadCast S (1ª Gen): RGB dual-zone via protocolo 0x04 0xF2 + 0x81 (Feature Report wValue=0x0300)
/// - QuadCast 2 (2ª Gen, 0x09AF): LED vermelho monocromático via protocolo 0x04 0xF2 + 0x81
/// - QuadCast 2 S (2ª Gen, 0x02B5): RGB completo via UniversalProtocol (HID Output 64B)
@MainActor
@Observable
final class QuadCastLightingController {
    static let hpVendorID: Int = QuadCastHardwareRegistry.hpVID
    static let quadCast2SControllerPID: Int = 0x02B5

    // Hardware detection state
    private(set) var isControllerConnected: Bool = false
    private(set) var controllerVID: Int? = nil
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

    /// Cor efetiva exibida e enviada ao microfone (travada em vermelho nos modelos monocromáticos)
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

    // Continuous direct-display loop for QuadCast S & QuadCast 2 (0x04 0xF2 refresh)
    private var directDisplayTask: Task<Void, Never>?
    private var hasUserConfiguredLighting: Bool = false
    private var effectStartDate: Date = Date()

    init() {
        startRGBHIDMonitoring()
        refreshControllerConnection()
    }

    // MARK: - Capability & Connection Detection

    /// Sincroniza a capacidade de LED com base no modelo detectado e re-escaneia o controlador USB.
    func syncWithAudioDevice(isConnected: Bool, model: QuadCastModel) {
        if !isConnected {
            stopDirectDisplayLoop()
            closeUSBInterface()
            if rgbHIDDevice == nil {
                isControllerConnected = false
                controllerVID = nil
                controllerPID = nil
                transportDescription = "Desconectado"
            }
            return
        }

        capability = model.lightingCapability
        if !capability.supportsCustomColors {
            selectedColor = .hyperXRed
        }
        if !availableModes.contains(mode) {
            mode = .solid
        }

        if model == .quadCast1 {
            stopDirectDisplayLoop()
            closeUSBInterface()
            isControllerConnected = false
            controllerVID = nil
            controllerPID = nil
            transportDescription = "Hardware fixo (sem controle USB)"
            lastStatusMessage = nil
            return
        }

        refreshControllerConnection()
    }

    func refreshControllerConnection() {
        // 1. QuadCast 2 S RGB HID controller (0x03F0:0x02B5)
        if rgbHIDDevice != nil {
            stopDirectDisplayLoop()
            isControllerConnected = true
            controllerVID = Self.hpVendorID
            controllerPID = Self.quadCast2SControllerPID
            capability = .fullRGB
            transportDescription = "USB HID Output (0x03F0:0x02B5)"
            return
        }

        // 2. QuadCast 2 (0x03F0:0x09AF) OR QuadCast S (0x0951:0x171F, 0x03F0:0x0F8B/028C/048C/068C)
        closeUSBInterface()
        if let opened = openDirectDisplayControllerInterface() {
            usbInterface = opened.interface
            isControllerConnected = true
            controllerVID = opened.vid
            controllerPID = opened.pid
            capability = opened.model.lightingCapability
            if !capability.supportsCustomColors {
                selectedColor = .hyperXRed
            }
            if !availableModes.contains(mode) {
                mode = .solid
            }
            transportDescription = String(format: "USB Feature 0x04/0xF2 (0x%04X:0x%04X)", opened.vid, opened.pid)
            lastStatusMessage = nil
            if hasUserConfiguredLighting {
                ensureDirectDisplayLoopRunning()
            }
        } else {
            stopDirectDisplayLoop()
            isControllerConnected = false
            controllerVID = nil
            controllerPID = nil
            if capability == .hardwareFixedRed {
                transportDescription = "Hardware fixo (sem controle USB)"
            } else {
                transportDescription = "Controlador LED não encontrado"
            }
        }
    }

    // MARK: - User Actions

    func setLightEnabled(_ enabled: Bool) {
        guard capability.supportsUSBControl else { return }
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
            sendDirectDisplayCurrentFrame(statusLabel: enabled ? "LED Ligado (\(brightness)%)" : "LED Desligado")
        }
    }

    func setBrightness(_ percent: Int, immediate: Bool = false) {
        guard capability.supportsUSBControl else { return }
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
                sendDirectDisplayCurrentFrame(statusLabel: "Brilho \(clamped)%")
            }
        }
    }

    func setMode(_ newMode: LightingMode) {
        guard capability.supportsUSBControl, availableModes.contains(newMode) else { return }
        mode = newMode
        hasUserConfiguredLighting = true
        effectStartDate = Date()

        isLightEnabled = (newMode != .off)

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
            sendDirectDisplayCurrentFrame(statusLabel: "Modo \(newMode.displayName)")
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
        } else {
            // QuadCast S (1ª Geração RGB) via 0x04 0xF2
            ensureDirectDisplayLoopRunning()
            sendDirectDisplayCurrentFrame(statusLabel: "Cor \(effectiveColor.hexString)")
        }
    }

    func setEffectSpeed(_ speed: Int) {
        guard capability.supportsUSBControl else { return }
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

    // MARK: - Direct Display Loop (0x04 0xF2 + 0x81) — QuadCast 2 (0x09AF) & QuadCast S (1st Gen RGB)

    private func ensureDirectDisplayLoopRunning() {
        guard rgbHIDDevice == nil, capability.supportsUSBControl else { return }
        guard directDisplayTask == nil else { return }

        directDisplayTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                self.sendDirectDisplayCurrentFrame(statusLabel: nil)
                try? await Task.sleep(for: .milliseconds(55))
            }
        }
    }

    private func stopDirectDisplayLoop() {
        directDisplayTask?.cancel()
        directDisplayTask = nil
    }

    private func computeDirectDisplayFrameColors() -> (upper: RGBColor, lower: RGBColor) {
        guard isLightEnabled, mode != .off, brightness > 0 else {
            let off = RGBColor(r: 0, g: 0, b: 0)
            return (off, off)
        }

        let baseLevel = Double(brightness) / 100.0
        let freq = 0.25 + (Double(effectSpeed) / 100.0) * 1.15
        let elapsed = Date().timeIntervalSince(effectStartDate)

        // Monochrome QuadCast 2: drive red channel only
        if !capability.supportsCustomColors {
            let level: Double
            if mode == .breathing {
                let wave = 0.5 + 0.5 * sin(elapsed * freq * 2.0 * .pi)
                level = baseLevel * (0.08 + 0.92 * wave)
            } else {
                level = baseLevel
            }
            let r = UInt8(clamping: Int((level * 255.0).rounded()))
            let c = RGBColor(r: r, g: 0, b: 0)
            return (c, c)
        }

        // Full RGB QuadCast S (dual-zone upper + lower)
        switch mode {
        case .solid:
            let c = effectiveColor.scaled(by: baseLevel)
            return (c, c)

        case .breathing:
            let wave = 0.5 + 0.5 * sin(elapsed * freq * 2.0 * .pi)
            let c = effectiveColor.scaled(by: baseLevel * (0.08 + 0.92 * wave))
            return (c, c)

        case .colorCycle:
            let hue = elapsed * freq * 0.35
            let c = RGBColor.fromHSV(hue: hue, saturation: 1.0, value: baseLevel)
            return (c, c)

        case .wave:
            let hueUpper = elapsed * freq * 0.45
            let hueLower = hueUpper + 0.22
            let upper = RGBColor.fromHSV(hue: hueUpper, saturation: 1.0, value: baseLevel)
            let lower = RGBColor.fromHSV(hue: hueLower, saturation: 1.0, value: baseLevel)
            return (upper, lower)

        case .off:
            let off = RGBColor(r: 0, g: 0, b: 0)
            return (off, off)
        }
    }

    private func sendDirectDisplayCurrentFrame(statusLabel: String?) {
        if usbInterface == nil {
            if let opened = openDirectDisplayControllerInterface() {
                usbInterface = opened.interface
                isControllerConnected = true
                controllerVID = opened.vid
                controllerPID = opened.pid
                transportDescription = String(format: "USB Feature 0x04/0xF2 (0x%04X:0x%04X)", opened.vid, opened.pid)
            }
        }

        guard let iface = usbInterface else {
            lastStatusMessage = "Controlador LED USB não disponível"
            return
        }

        let header = UniversalProtocol.makeQuadCast2DisplayHeader()
        let colors = computeDirectDisplayFrameColors()
        let dataPacket = UniversalProtocol.makeQuadCast2DisplayFrame(upper: colors.upper, lower: colors.lower)

        do {
            try sendFeatureReport(iface: iface, packet: header)
            try sendFeatureReport(iface: iface, packet: dataPacket)
            if let statusLabel {
                lastStatusMessage = "Aplicado no hardware: \(statusLabel)"
            }
        } catch {
            lastStatusMessage = "Erro USB LED: \(error.localizedDescription)"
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

    private func openDirectDisplayControllerInterface() -> (interface: IOUSBHostInterface, vid: Int, pid: Int, model: QuadCastModel)? {
        for target in QuadCastHardwareRegistry.allDirectDisplayLEDIDs {
            guard let cfMatch = IOServiceMatching(kIOUSBHostDeviceClassName) else { continue }
            let matching = cfMatch as NSMutableDictionary
            matching["idVendor"] = target.vid
            matching["idProduct"] = target.pid

            var iter: io_iterator_t = 0
            guard IOServiceGetMatchingServices(kIOMainPortDefault, matching, &iter) == KERN_SUCCESS else {
                continue
            }
            defer { IOObjectRelease(iter) }

            let devSvc = IOIteratorNext(iter)
            guard devSvc != 0 else { continue }
            defer { IOObjectRelease(devSvc) }

            var childIter: io_iterator_t = 0
            guard IORegistryEntryGetChildIterator(devSvc, kIOServicePlane, &childIter) == KERN_SUCCESS else {
                continue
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
                        let model = QuadCastHardwareRegistry.model(forVendorID: target.vid, productID: target.pid) ?? .quadCast2
                        return (iface, target.vid, target.pid, model)
                    }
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
            kIOHIDVendorIDKey as String: Self.hpVendorID,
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
                this.controllerVID = QuadCastLightingController.hpVendorID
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
