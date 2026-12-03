import Foundation
import Observation
import SwiftUI

/// Família completa de microfones HyperX QuadCast suportados pelo QuadRegulation.
enum QuadCastModel: String, Equatable, CaseIterable {
    case quadCast1
    case quadCastS
    case quadCast2
    case quadCast2S

    var displayName: String {
        switch self {
        case .quadCast1: return "HyperX QuadCast (1ª Geração)"
        case .quadCastS: return "HyperX QuadCast S (1ª Geração)"
        case .quadCast2: return "HyperX QuadCast 2 (2ª Geração)"
        case .quadCast2S: return "HyperX QuadCast 2 S (2ª Geração)"
        }
    }

    var generationLabel: String {
        switch self {
        case .quadCast1, .quadCastS: return "1ª Geração"
        case .quadCast2, .quadCast2S: return "2ª Geração"
        }
    }

    /// Apenas a 2ª geração (RealtekV7 HID 0x77) permite trocar padrão polar e HPF por software.
    var supportsSoftwarePolarPattern: Bool {
        switch self {
        case .quadCast2, .quadCast2S: return true
        case .quadCast1, .quadCastS: return false
        }
    }

    var supportsHighPassFilter: Bool {
        switch self {
        case .quadCast2, .quadCast2S: return true
        case .quadCast1, .quadCastS: return false
        }
    }

    var lightingCapability: LightingCapability {
        switch self {
        case .quadCast1: return .hardwareFixedRed
        case .quadCastS: return .fullRGB
        case .quadCast2: return .monochromeRed
        case .quadCast2S: return .fullRGB
        }
    }
}

/// Catálogo oficial de VIDs e PIDs conhecidos (Kingston 0x0951 e HP 0x03F0) de todas as revisões QuadCast.
enum QuadCastHardwareRegistry {
    static let kingstonVID: Int = 0x0951
    static let hpVID: Int = 0x03F0

    struct USBID: Hashable {
        let vid: Int
        let pid: Int
    }

    /// 2ª Geração — interfaces de áudio/DSP RealtekV7 (Report ID 0x77)
    static let quadCast2AudioIDs: [USBID] = [
        USBID(vid: hpVID, pid: 0x07B4)
    ]

    static let quadCast2SAudioIDs: [USBID] = [
        USBID(vid: hpVID, pid: 0x0D84),
        USBID(vid: hpVID, pid: 0x0FB4)
    ]

    /// 2ª Geração — controladores dedicados de iluminação LED
    static let quadCast2LEDIDs: [USBID] = [
        USBID(vid: hpVID, pid: 0x09AF)
    ]

    static let quadCast2SLEDIDs: [USBID] = [
        USBID(vid: hpVID, pid: 0x02B5)
    ]

    /// 1ª Geração — HyperX QuadCast S (RGB via protocolo 0x04 0xF2 + áudio CoreAudio)
    static let quadCastSIDs: [USBID] = [
        USBID(vid: kingstonVID, pid: 0x171F),
        USBID(vid: hpVID, pid: 0x0F8B),
        USBID(vid: hpVID, pid: 0x028C),
        USBID(vid: hpVID, pid: 0x048C),
        USBID(vid: hpVID, pid: 0x068C)
    ]

    /// 1ª Geração — HyperX QuadCast original (LED vermelho fixo + áudio CoreAudio)
    static let quadCast1IDs: [USBID] = [
        USBID(vid: kingstonVID, pid: 0x16DF),
        USBID(vid: hpVID, pid: 0x058B),
        USBID(vid: hpVID, pid: 0x0D8B),
        USBID(vid: hpVID, pid: 0x0B8C)
    ]

    /// Todos os dispositivos que usam o protocolo direto 0x04 0xF2 + 0x81 (Feature Report wValue=0x0300)
    static var allDirectDisplayLEDIDs: [USBID] {
        quadCast2LEDIDs + quadCastSIDs
    }

    /// Todos os dispositivos de 1ª geração detectáveis por USB / CoreAudio
    static var allGen1IDs: [USBID] {
        quadCastSIDs + quadCast1IDs
    }

    static func model(forVendorID vid: Int, productID pid: Int, productName: String? = nil) -> QuadCastModel? {
        let id = USBID(vid: vid, pid: pid)
        if quadCast2AudioIDs.contains(id) || quadCast2LEDIDs.contains(id) { return .quadCast2 }
        if quadCast2SAudioIDs.contains(id) || quadCast2SLEDIDs.contains(id) { return .quadCast2S }
        if quadCastSIDs.contains(id) { return .quadCastS }
        if quadCast1IDs.contains(id) { return .quadCast1 }

        // Fallback pelo nome do produto caso exista uma revisão regional futura
        if let name = productName?.lowercased(), name.contains("quadcast") {
            if name.contains("2 s") || name.contains("2s") { return .quadCast2S }
            if name.contains("2") { return .quadCast2 }
            if name.contains(" s") || name.hasSuffix("s") { return .quadCastS }
            return .quadCast1
        }
        return nil
    }
}

/// Padrões polares suportados pela linha HyperX QuadCast.
enum PolarPattern: UInt8, CaseIterable, Identifiable, Equatable {
    case cardioid = 0x00
    case omnidirectional = 0x01
    case stereo = 0x02
    case bidirectional = 0x03

    var id: UInt8 { rawValue }

    /// Código de hardware RealtekV7 (0x77 0x05) específico por modelo.
    func hardwareCode(for model: QuadCastModel) -> UInt8 {
        switch model {
        case .quadCast2S:
            switch self {
            case .bidirectional: return 0x00
            case .cardioid: return 0x01
            case .omnidirectional: return 0x02
            case .stereo: return 0x03
            }
        case .quadCast2, .quadCast1, .quadCastS:
            // Verificado fisicamente no HyperX QuadCast 2 (0x03F0:0x07B4)
            return rawValue
        }
    }

    static func from(hardwareCode: UInt8, model: QuadCastModel) -> PolarPattern? {
        switch model {
        case .quadCast2S:
            switch hardwareCode {
            case 0x00: return .bidirectional
            case 0x01: return .cardioid
            case 0x02: return .omnidirectional
            case 0x03: return .stereo
            default: return nil
            }
        case .quadCast2, .quadCast1, .quadCastS:
            return PolarPattern(rawValue: hardwareCode)
        }
    }

    var displayName: String {
        switch self {
        case .cardioid: return "Cardioide"
        case .omnidirectional: return "Omnidirecional"
        case .stereo: return "Estéreo"
        case .bidirectional: return "Bidirecional"
        }
    }

    var shortRole: String {
        switch self {
        case .cardioid: return "Voz solo & Streaming"
        case .omnidirectional: return "360° & Reuniões"
        case .stereo: return "Instrumentos & ASMR"
        case .bidirectional: return "Entrevistas (Frente/Trás)"
        }
    }

    var description: String {
        switch self {
        case .cardioid: return "Capta som da frente e rejeita ruídos traseiros — ideal para voz solo, streaming e podcasts."
        case .omnidirectional: return "Capta 360° uniformemente ao redor — ideal para mesas-redondas, grupos e som ambiente."
        case .stereo: return "Capta canais esquerdo e direito separados — ideal para instrumentos acústicos e ASMR."
        case .bidirectional: return "Capta frente e trás rejeitando as laterais — ideal para entrevistas frente a frente."
        }
    }

    var symbolName: String {
        switch self {
        case .cardioid: return "heart.fill"
        case .omnidirectional: return "circle.fill"
        case .stereo: return "dot.radiowaves.left.and.right"
        case .bidirectional: return "circle.grid.2x1.fill"
        }
    }
}

enum LightingCapability: Equatable {
    case hardwareFixedRed
    case monochromeRed
    case fullRGB

    var supportsUSBControl: Bool {
        self != .hardwareFixedRed
    }

    var supportsCustomColors: Bool {
        self == .fullRGB
    }

    var badgeTitle: String {
        switch self {
        case .hardwareFixedRed: return "LED Vermelho Fixo (Hardware)"
        case .monochromeRed: return "LED Monocromático (Apenas Vermelho)"
        case .fullRGB: return "Iluminação RGB Completa"
        }
    }

    var detailDescription: String {
        switch self {
        case .hardwareFixedRed:
            return "HyperX QuadCast (1ª Geração) detectado — o LED vermelho é controlado apenas pelo hardware (acende quando ativo e apaga ao mutar no sensor superior)."
        case .monochromeRed:
            return "HyperX QuadCast 2 detectado — hardware equipado exclusivamente com LED vermelho. Controle a intensidade (brilho), modo e ativação do LED."
        case .fullRGB:
            return "Modelo com LEDs RGB completos detectado (QuadCast S / QuadCast 2 S). Personalize cores, intensidade e efeitos em tempo real."
        }
    }
}

enum LightingMode: UInt8, CaseIterable, Identifiable, Equatable {
    case solid = 1
    case breathing = 2
    case wave = 3
    case colorCycle = 4
    case off = 0

    var id: UInt8 { rawValue }

    var displayName: String {
        switch self {
        case .solid: return "Sólido"
        case .breathing: return "Respiração"
        case .wave: return "Onda"
        case .colorCycle: return "Ciclo RGB"
        case .off: return "Desligado"
        }
    }

    var symbolName: String {
        switch self {
        case .solid: return "sun.max.fill"
        case .breathing: return "waveform.path.ecg"
        case .wave: return "water.waves"
        case .colorCycle: return "rainbow"
        case .off: return "moon.fill"
        }
    }

    static func availableModes(for capability: LightingCapability) -> [LightingMode] {
        switch capability {
        case .hardwareFixedRed:
            return [.solid]
        case .monochromeRed:
            return [.solid, .breathing, .off]
        case .fullRGB:
            return [.solid, .breathing, .wave, .colorCycle, .off]
        }
    }
}

struct RGBColor: Equatable, Hashable {
    var r: UInt8
    var g: UInt8
    var b: UInt8

    static let hyperXRed = RGBColor(r: 255, g: 24, b: 38)

    static let presets: [(name: String, color: RGBColor)] = [
        ("Vermelho HyperX", .hyperXRed),
        ("Laranja", RGBColor(r: 255, g: 110, b: 20)),
        ("Amarelo", RGBColor(r: 255, g: 210, b: 20)),
        ("Verde", RGBColor(r: 30, g: 220, b: 90)),
        ("Ciano", RGBColor(r: 0, g: 215, b: 255)),
        ("Azul", RGBColor(r: 30, g: 110, b: 255)),
        ("Roxo", RGBColor(r: 165, g: 55, b: 255)),
        ("Rosa", RGBColor(r: 255, g: 45, b: 155)),
        ("Branco", RGBColor(r: 255, g: 255, b: 255))
    ]

    var swiftUIColor: Color {
        Color(red: Double(r) / 255.0, green: Double(g) / 255.0, blue: Double(b) / 255.0)
    }

    var hexString: String {
        String(format: "#%02X%02X%02X", r, g, b)
    }

    func scaled(by factor: Double) -> RGBColor {
        let clamped = min(max(factor, 0.0), 1.0)
        return RGBColor(
            r: UInt8(clamping: Int((Double(r) * clamped).rounded())),
            g: UInt8(clamping: Int((Double(g) * clamped).rounded())),
            b: UInt8(clamping: Int((Double(b) * clamped).rounded()))
        )
    }

    static func fromHSV(hue: Double, saturation: Double = 1.0, value: Double = 1.0) -> RGBColor {
        let h = ((hue.truncatingRemainder(dividingBy: 1.0)) + 1.0).truncatingRemainder(dividingBy: 1.0) * 6.0
        let i = Int(floor(h))
        let f = h - Double(i)
        let p = value * (1.0 - saturation)
        let q = value * (1.0 - f * saturation)
        let t = value * (1.0 - (1.0 - f) * saturation)
        let (r, g, b): (Double, Double, Double)
        switch i % 6 {
        case 0: (r, g, b) = (value, t, p)
        case 1: (r, g, b) = (q, value, p)
        case 2: (r, g, b) = (p, value, t)
        case 3: (r, g, b) = (p, q, value)
        case 4: (r, g, b) = (t, p, value)
        default: (r, g, b) = (value, p, q)
        }
        return RGBColor(
            r: UInt8(clamping: Int((r * 255.0).rounded())),
            g: UInt8(clamping: Int((g * 255.0).rounded())),
            b: UInt8(clamping: Int((b * 255.0).rounded()))
        )
    }

    init(r: UInt8, g: UInt8, b: UInt8) {
        self.r = r
        self.g = g
        self.b = b
    }

    init(swiftUIColor: Color) {
        let nsColor = NSColor(swiftUIColor).usingColorSpace(.sRGB) ?? NSColor.red
        self.r = UInt8(clamping: Int((nsColor.redComponent * 255.0).rounded()))
        self.g = UInt8(clamping: Int((nsColor.greenComponent * 255.0).rounded()))
        self.b = UInt8(clamping: Int((nsColor.blueComponent * 255.0).rounded()))
    }
}

struct QuadCastDeviceInfo: Equatable {
    var model: QuadCastModel = .quadCast2
    var productName: String = "HyperX QuadCast 2"
    var manufacturer: String = "HP, Inc"
    var vendorID: Int = 0x03F0
    var productID: Int = 0x07B4
    var bcdDevice: Int = 0
    var serialNumber: String = "—"
    var firmwareInfoString: String = "—"

    var vidPidFormatted: String {
        String(format: "0x%04X:0x%04X", vendorID, productID)
    }

    var bcdFormatted: String {
        String(format: "0x%04X", bcdDevice)
    }

    var lightingCapability: LightingCapability {
        model.lightingCapability
    }
}

struct HIDLogEntry: Identifiable {
    enum Direction: String {
        case outgoing = "OUT"
        case incoming = "IN"
        case info = "INFO"
        case error = "ERR"
    }

    let id = UUID()
    let timestamp = Date()
    let direction: Direction
    let summary: String
    let hexPayload: String
}

/// Preferência de tema visual do QuaQuad (Claro, Escuro ou Padrão do Sistema).
enum AppTheme: String, CaseIterable, Identifiable {
    case system = "system"
    case light = "light"
    case dark = "dark"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .system: return "Padrão do Sistema"
        case .light: return "Claro"
        case .dark: return "Escuro"
        }
    }

    var symbolName: String {
        switch self {
        case .system: return "laptopcomputer"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

/// Gerencia a aparência global do app (fonte única de verdade via @Observable + AppKit NSApp/NSWindow)
/// e adapta automaticamente o ícone no Dock conforme o tema do macOS.
@MainActor
@Observable
final class AppThemeManager {
    static let shared = AppThemeManager()
    private static let defaultsKey = "appTheme"

    var selectedTheme: AppTheme {
        didSet {
            UserDefaults.standard.set(selectedTheme.rawValue, forKey: Self.defaultsKey)
            applyCurrentAppearance()
        }
    }

    private var observer: NSObjectProtocol?

    private init() {
        let saved = UserDefaults.standard.string(forKey: Self.defaultsKey)
        self.selectedTheme = saved.flatMap(AppTheme.init(rawValue:)) ?? .system

        observer = DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("AppleInterfaceThemeChangedNotification"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.applyCurrentAppearance()
            }
        }
    }

    func applyCurrentAppearance() {
        let targetAppearance: NSAppearance?
        switch selectedTheme {
        case .system:
            targetAppearance = nil
        case .light:
            targetAppearance = NSAppearance(named: .aqua)
        case .dark:
            targetAppearance = NSAppearance(named: .darkAqua)
        }

        // No macOS, aplicar via NSApp.appearance + janelas individuais garante que AppKit e SwiftUI
        // (titlebar, .bar, List, Text, MenuBarExtra) mudem juntos sem ficar presos no modo anterior.
        NSApp.appearance = targetAppearance
        for window in NSApp.windows {
            window.appearance = targetAppearance
            window.invalidateShadow()
        }
        updateDockIconForCurrentSystemTheme()
    }

    /// Atualiza o ícone no Dock para acompanhar o tema escolhido no macOS (Claro/Escuro).
    func updateDockIconForCurrentSystemTheme() {
        let isSystemDark = UserDefaults.standard.string(forKey: "AppleInterfaceStyle") == "Dark"
        let iconName = isSystemDark ? "AppIconDark" : "AppIconLight"
        if let img = NSImage(named: iconName) {
            NSApp.applicationIconImage = img
        }
    }
}
