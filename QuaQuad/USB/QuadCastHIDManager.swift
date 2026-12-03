import Foundation
import IOKit
import IOKit.hid
import IOUSBHost
import Observation

/// Gerenciador unificado para toda a linha HyperX QuadCast:
/// - 2ª Geração (QuadCast 2 & QuadCast 2 S): protocolo RealtekV7 HID (Report ID 0x77)
/// - 1ª Geração (QuadCast 1 & QuadCast S): detecção USB + controle de Ganho/Mute via CoreAudio UAC
@MainActor
@Observable
final class QuadCastHIDManager {
    static let vendorID: Int = QuadCastHardwareRegistry.hpVID
    static let supportedAudioPIDs: [Int] = (
        QuadCastHardwareRegistry.quadCast2AudioIDs + QuadCastHardwareRegistry.quadCast2SAudioIDs
    ).map(\.pid)

    // Connection & Device metadata
    private(set) var isConnected: Bool = false
    private(set) var isSyncing: Bool = false
    private(set) var isUsingCoreAudioFallback: Bool = false
    private(set) var deviceInfo = QuadCastDeviceInfo()
    private(set) var lastError: String? = nil

    // Live hardware state
    var polarPattern: PolarPattern = .cardioid
    var isMuted: Bool = false
    var highPassFilterEnabled: Bool = false
    var micGain: Int = 100

    // Optional QuadCast 2 S / extended RealtekV7 features
    private(set) var supportsHeadphoneVolume: Bool = false
    private(set) var supportsMonitoring: Bool = false
    var headphoneVolume: Int = 50
    var monitoringBalance: Int = 50
    var monitoringEnabled: Bool = false

    // Diagnostic log
    private(set) var logs: [HIDLogEntry] = []

    // Reference to CoreAudioMonitor for 1st-gen UAC gain/mute control
    weak var coreAudio: CoreAudioMonitor?

    // IOKit internals
    private var manager: IOHIDManager?
    private var activeDevice: IOHIDDevice?
    private var inputBuffer: UnsafeMutablePointer<UInt8>?
    private var gainDebounceTask: Task<Void, Never>?
    private var headphoneDebounceTask: Task<Void, Never>?
    private var balanceDebounceTask: Task<Void, Never>?
    private var gen1PollTask: Task<Void, Never>?

    init() {
        startMonitoring()
    }

    func startMonitoring() {
        guard manager == nil else { return }

        let mgr = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let matchCriteria: [[String: Any]] = Self.supportedAudioPIDs.map { pid in
            [
                kIOHIDVendorIDKey as String: Self.vendorID,
                kIOHIDProductIDKey as String: pid
            ]
        }
        IOHIDManagerSetDeviceMatchingMultiple(mgr, matchCriteria as CFArray)

        let context = Unmanaged.passUnretained(self).toOpaque()

        IOHIDManagerRegisterDeviceMatchingCallback(mgr, { ctx, _, _, device in
            guard let ctx else { return }
            let this = Unmanaged<QuadCastHIDManager>.fromOpaque(ctx).takeUnretainedValue()
            Task { @MainActor in
                this.handleDeviceMatched(device)
            }
        }, context)

        IOHIDManagerRegisterDeviceRemovalCallback(mgr, { ctx, _, _, device in
            guard let ctx else { return }
            let this = Unmanaged<QuadCastHIDManager>.fromOpaque(ctx).takeUnretainedValue()
            Task { @MainActor in
                this.handleDeviceRemoved(device)
            }
        }, context)

        IOHIDManagerScheduleWithRunLoop(mgr, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
        let openResult = IOHIDManagerOpen(mgr, IOOptionBits(kIOHIDOptionsTypeNone))
        manager = mgr

        if openResult == kIOReturnSuccess {
            appendLog(.info, "IOHIDManager iniciado — aguardando HyperX QuadCast (1ª ou 2ª geração)")
        } else {
            let msg = String(format: "Falha ao abrir IOHIDManager (0x%08X)", UInt32(bitPattern: openResult))
            lastError = msg
            appendLog(.error, msg)
        }

        startGen1USBWatcher()
    }

    func stopMonitoring() {
        gen1PollTask?.cancel()
        gen1PollTask = nil
        cleanupActiveDevice()
        if let mgr = manager {
            IOHIDManagerUnscheduleFromRunLoop(mgr, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
            IOHIDManagerClose(mgr, IOOptionBits(kIOHIDOptionsTypeNone))
            manager = nil
        }
    }

    // MARK: - 1st-Generation QuadCast (QuadCast 1 & QuadCast S) USB Detection

    private func startGen1USBWatcher() {
        gen1PollTask?.cancel()
        gen1PollTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { break }
                if self.activeDevice == nil {
                    self.scanForGen1QuadCast()
                }
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    private func scanForGen1QuadCast() {
        guard activeDevice == nil else { return }

        if let detected = probeGen1USBDevice() {
            let wasConnected = isConnected && isUsingCoreAudioFallback && deviceInfo.productID == detected.productID
            deviceInfo = detected
            isUsingCoreAudioFallback = true
            isConnected = true
            lastError = nil
            supportsHeadphoneVolume = false
            supportsMonitoring = false

            if !wasConnected {
                appendLog(.info, "Conectado (1ª Geração): \(detected.productName) (\(detected.vidPidFormatted))")
                syncGen1CoreAudioState()
            }
        } else if isUsingCoreAudioFallback {
            isUsingCoreAudioFallback = false
            isConnected = false
            isSyncing = false
            appendLog(.info, "HyperX QuadCast (1ª Geração) desconectado")
        }
    }

    private func probeGen1USBDevice() -> QuadCastDeviceInfo? {
        guard let cfMatch = IOServiceMatching(kIOUSBHostDeviceClassName) else { return nil }
        var iter: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, cfMatch, &iter) == KERN_SUCCESS else {
            return nil
        }
        defer { IOObjectRelease(iter) }

        var svc = IOIteratorNext(iter)
        while svc != 0 {
            defer {
                IOObjectRelease(svc)
                svc = IOIteratorNext(iter)
            }
            guard let vid = usbIntProperty(svc, key: "idVendor"),
                  let pid = usbIntProperty(svc, key: "idProduct") else {
                continue
            }
            let prodName = usbStringProperty(svc, key: "USB Product Name")
            guard let model = QuadCastHardwareRegistry.model(forVendorID: vid, productID: pid, productName: prodName),
                  (model == .quadCast1 || model == .quadCastS) else {
                continue
            }

            var info = QuadCastDeviceInfo()
            info.model = model
            info.productName = prodName ?? model.displayName
            info.manufacturer = usbStringProperty(svc, key: "USB Vendor Name") ?? (vid == QuadCastHardwareRegistry.kingstonVID ? "Kingston" : "HP, Inc")
            info.vendorID = vid
            info.productID = pid
            info.bcdDevice = usbIntProperty(svc, key: "bcdDevice") ?? 0
            info.serialNumber = usbStringProperty(svc, key: "USB Serial Number") ?? "—"
            return info
        }
        return nil
    }

    private func syncGen1CoreAudioState() {
        coreAudio?.refreshCoreAudioInfo()
        if let gain = coreAudio?.readInputGainPercent() {
            micGain = gain
        }
        if let muted = coreAudio?.readInputMute() {
            isMuted = muted
        }
    }

    // MARK: - 2nd-Generation Device Lifecycle (RealtekV7 HID)

    private func handleDeviceMatched(_ device: IOHIDDevice) {
        let maxOut = intProperty(device, key: kIOHIDMaxOutputReportSizeKey) ?? 0
        guard maxOut >= RealtekV7Protocol.packetSize else {
            return
        }

        if let current = activeDevice, CFEqual(current, device) {
            return
        }

        cleanupActiveDevice()
        activeDevice = device
        isUsingCoreAudioFallback = false

        var info = QuadCastDeviceInfo()
        info.productName = stringProperty(device, key: kIOHIDProductKey) ?? "HyperX QuadCast 2"
        info.manufacturer = stringProperty(device, key: kIOHIDManufacturerKey) ?? "HP, Inc"
        info.vendorID = intProperty(device, key: kIOHIDVendorIDKey) ?? Self.vendorID
        info.productID = intProperty(device, key: kIOHIDProductIDKey) ?? 0x07B4
        info.bcdDevice = intProperty(device, key: kIOHIDVersionNumberKey) ?? 0
        info.serialNumber = stringProperty(device, key: kIOHIDSerialNumberKey) ?? "—"
        info.model = QuadCastHardwareRegistry.model(
            forVendorID: info.vendorID,
            productID: info.productID,
            productName: info.productName
        ) ?? .quadCast2
        deviceInfo = info

        let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: RealtekV7Protocol.packetSize)
        buf.initialize(repeating: 0, count: RealtekV7Protocol.packetSize)
        inputBuffer = buf

        let context = Unmanaged.passUnretained(self).toOpaque()
        IOHIDDeviceRegisterInputReportCallback(
            device,
            buf,
            RealtekV7Protocol.packetSize,
            { ctx, _, _, _, reportID, report, reportLength in
                guard let ctx, reportLength > 0 else { return }
                let bytes = Array(UnsafeBufferPointer(start: report, count: reportLength))
                let this = Unmanaged<QuadCastHIDManager>.fromOpaque(ctx).takeUnretainedValue()
                Task { @MainActor in
                    this.handleInputReport(reportID: UInt32(reportID), bytes: bytes)
                }
            },
            context
        )

        isConnected = true
        lastError = nil
        supportsHeadphoneVolume = false
        supportsMonitoring = false
        appendLog(.info, "Conectado (\(info.model.generationLabel)): \(info.productName) (\(info.vidPidFormatted), S/N \(info.serialNumber))")

        Task {
            await refreshAllState()
        }
    }

    private func handleDeviceRemoved(_ device: IOHIDDevice) {
        guard let current = activeDevice, CFEqual(current, device) else { return }
        cleanupActiveDevice()
        isConnected = false
        isSyncing = false
        appendLog(.info, "Microfone desconectado")
    }

    private func cleanupActiveDevice() {
        gainDebounceTask?.cancel()
        headphoneDebounceTask?.cancel()
        balanceDebounceTask?.cancel()

        if let dev = activeDevice {
            IOHIDDeviceRegisterInputReportCallback(dev, inputBuffer ?? UnsafeMutablePointer<UInt8>.allocate(capacity: 1), 0, nil, nil)
        }
        if let buf = inputBuffer {
            buf.deinitialize(count: RealtekV7Protocol.packetSize)
            buf.deallocate()
            inputBuffer = nil
        }
        activeDevice = nil
    }

    // MARK: - Public Controls

    func refreshAllState() async {
        guard isConnected else { return }

        if isUsingCoreAudioFallback {
            isSyncing = true
            syncGen1CoreAudioState()
            isSyncing = false
            return
        }

        isSyncing = true
        defer { isSyncing = false }

        let queries: [(RealtekV7Protocol.Opcode, String)] = [
            (.getDeviceInfo, "GET Device Info"),
            (.getPolarPattern, "GET Padrão Polar"),
            (.getMicMute, "GET Mute"),
            (.getHighPassFilter, "GET High-Pass Filter"),
            (.getMicGain, "GET Ganho do Mic"),
            (.getHeadphoneVolume, "GET Volume Fone"),
            (.getMonitoringBalance, "GET Balanço Monitoramento"),
            (.getMonitoringEnable, "GET Monitoramento Ativo")
        ]

        for (opcode, label) in queries {
            guard isConnected else { break }
            send(opcode: opcode, value: 0x00, label: label)
            try? await Task.sleep(for: .milliseconds(35))
        }
    }

    func setPolarPattern(_ pattern: PolarPattern) {
        guard deviceInfo.model.supportsSoftwarePolarPattern else { return }
        polarPattern = pattern
        let hwCode = pattern.hardwareCode(for: deviceInfo.model)
        send(opcode: .setPolarPattern, value: hwCode, label: "SET Padrão Polar -> \(pattern.displayName)")
    }

    func setMuted(_ muted: Bool) {
        isMuted = muted
        if isUsingCoreAudioFallback {
            let ok = coreAudio?.setInputMute(muted) ?? false
            appendLog(ok ? .outgoing : .error, "CoreAudio Mute -> \(muted ? "Mutado" : "Ativo")")
        } else {
            send(opcode: .setMicMute, value: muted ? 0x01 : 0x00, label: "SET Mute -> \(muted ? "Mutado" : "Ativo")")
        }
    }

    func toggleMute() {
        setMuted(!isMuted)
    }

    func setHighPassFilter(_ enabled: Bool) {
        guard deviceInfo.model.supportsHighPassFilter else { return }
        highPassFilterEnabled = enabled
        send(opcode: .setHighPassFilter, value: enabled ? 0x01 : 0x00, label: "SET HPF -> \(enabled ? "Ligado" : "Desligado")")
    }

    func setMicGain(_ gain: Int, immediate: Bool = false) {
        let clamped = min(max(gain, 0), 100)
        micGain = clamped

        if isUsingCoreAudioFallback {
            gainDebounceTask?.cancel()
            if immediate {
                _ = coreAudio?.setInputGainPercent(clamped)
                appendLog(.outgoing, "CoreAudio Ganho -> \(clamped)%")
            } else {
                gainDebounceTask = Task {
                    try? await Task.sleep(for: .milliseconds(35))
                    guard !Task.isCancelled else { return }
                    _ = coreAudio?.setInputGainPercent(clamped)
                }
            }
            return
        }

        gainDebounceTask?.cancel()
        if immediate {
            send(opcode: .setMicGain, value: UInt8(clamped), label: "SET Ganho -> \(clamped)%")
        } else {
            gainDebounceTask = Task {
                try? await Task.sleep(for: .milliseconds(45))
                guard !Task.isCancelled else { return }
                send(opcode: .setMicGain, value: UInt8(clamped), label: "SET Ganho -> \(clamped)%")
            }
        }
    }

    func setHeadphoneVolume(_ level: Int) {
        let clamped = min(max(level, 0), 100)
        headphoneVolume = clamped
        headphoneDebounceTask?.cancel()
        headphoneDebounceTask = Task {
            try? await Task.sleep(for: .milliseconds(45))
            guard !Task.isCancelled else { return }
            send(opcode: .setHeadphoneVolume, value: UInt8(clamped), label: "SET Volume Fone -> \(clamped)%")
        }
    }

    func setMonitoringBalance(_ level: Int) {
        let clamped = min(max(level, 0), 100)
        monitoringBalance = clamped
        balanceDebounceTask?.cancel()
        balanceDebounceTask = Task {
            try? await Task.sleep(for: .milliseconds(45))
            guard !Task.isCancelled else { return }
            send(opcode: .setMonitoringBalance, value: UInt8(clamped), label: "SET Balanço -> \(clamped)%")
        }
    }

    func setMonitoringEnabled(_ enabled: Bool) {
        monitoringEnabled = enabled
        send(opcode: .setMonitoringEnable, value: enabled ? 0x01 : 0x00, label: "SET Monitoramento -> \(enabled ? "Ligado" : "Desligado")")
    }

    func clearLogs() {
        logs.removeAll()
    }

    // MARK: - Low-Level HID I/O

    private func send(opcode: RealtekV7Protocol.Opcode, value: UInt8, label: String) {
        guard let dev = activeDevice else { return }
        let pkt = RealtekV7Protocol.makePacket(opcode: opcode, value: value)
        let kr = pkt.withUnsafeBufferPointer { ptr in
            IOHIDDeviceSetReport(
                dev,
                kIOHIDReportTypeOutput,
                CFIndex(RealtekV7Protocol.reportID),
                ptr.baseAddress!,
                pkt.count
            )
        }

        if kr == kIOReturnSuccess {
            appendLog(.outgoing, label, hex: RealtekV7Protocol.formatHex(pkt, maxCount: 8))
        } else {
            let msg = String(format: "Erro ao enviar %@ (0x%08X)", label, UInt32(bitPattern: kr))
            lastError = msg
            appendLog(.error, msg, hex: RealtekV7Protocol.formatHex(pkt, maxCount: 8))
        }
    }

    private func handleInputReport(reportID: UInt32, bytes: [UInt8]) {
        guard reportID == UInt32(RealtekV7Protocol.reportID),
              let parsed = RealtekV7Protocol.parse(report: bytes, model: deviceInfo.model) else {
            return
        }

        let hex = RealtekV7Protocol.formatHex(bytes, maxCount: 16)

        switch parsed {
        case let .deviceInfo(vid, pid, bcd, ascii):
            deviceInfo.vendorID = Int(vid)
            deviceInfo.productID = Int(pid)
            deviceInfo.bcdDevice = Int(bcd)
            if let detected = QuadCastHardwareRegistry.model(forVendorID: Int(vid), productID: Int(pid), productName: deviceInfo.productName) {
                deviceInfo.model = detected
            }
            if !ascii.isEmpty {
                deviceInfo.firmwareInfoString = ascii
            }
            appendLog(.incoming, "DeviceInfo: \(ascii) (bcd 0x\(String(format: "%04X", bcd)))", hex: hex)

        case let .polarPattern(pattern):
            polarPattern = pattern
            appendLog(.incoming, "Padrão Polar: \(pattern.displayName)", hex: hex)

        case let .micMute(muted):
            isMuted = muted
            appendLog(.incoming, "Mute: \(muted ? "Mutado" : "Ativo")", hex: hex)

        case let .highPassFilter(enabled):
            highPassFilterEnabled = enabled
            appendLog(.incoming, "High-Pass Filter: \(enabled ? "Ligado" : "Desligado")", hex: hex)

        case let .micGain(level):
            micGain = level
            appendLog(.incoming, "Ganho do Mic: \(level)%", hex: hex)

        case let .headphoneVolume(level):
            supportsHeadphoneVolume = true
            headphoneVolume = level
            appendLog(.incoming, "Volume Fone: \(level)%", hex: hex)

        case let .monitoringBalance(level):
            supportsMonitoring = true
            monitoringBalance = level
            appendLog(.incoming, "Balanço Monitoramento: \(level)%", hex: hex)

        case let .monitoringEnable(enabled):
            supportsMonitoring = true
            monitoringEnabled = enabled
            appendLog(.incoming, "Monitoramento: \(enabled ? "Ligado" : "Desligado")", hex: hex)

        case let .unknown(op, val):
            appendLog(.incoming, String(format: "Opcode 0x%02X = 0x%02X", op, val), hex: hex)
        }
    }

    // MARK: - Helpers

    private func appendLog(_ direction: HIDLogEntry.Direction, _ summary: String, hex: String = "") {
        logs.insert(HIDLogEntry(direction: direction, summary: summary, hexPayload: hex), at: 0)
        if logs.count > 120 {
            logs.removeLast(logs.count - 120)
        }
    }

    private func stringProperty(_ device: IOHIDDevice, key: String) -> String? {
        guard let val = IOHIDDeviceGetProperty(device, key as CFString) else { return nil }
        return val as? String
    }

    private func intProperty(_ device: IOHIDDevice, key: String) -> Int? {
        guard let val = IOHIDDeviceGetProperty(device, key as CFString) else { return nil }
        return (val as? NSNumber)?.intValue
    }

    private func usbStringProperty(_ service: io_service_t, key: String) -> String? {
        IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? String
    }

    private func usbIntProperty(_ service: io_service_t, key: String) -> Int? {
        (IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? NSNumber)?.intValue
    }
}
