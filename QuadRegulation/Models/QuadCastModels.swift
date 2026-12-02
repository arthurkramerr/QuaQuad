import Foundation
import SwiftUI

/// Mapeamento verificado fisicamente no HyperX QuadCast 2 (0x03F0:0x07B4)
enum PolarPattern: UInt8, CaseIterable, Identifiable, Equatable {
    case cardioid = 0x00
    case omnidirectional = 0x01
    case stereo = 0x02
    case bidirectional = 0x03

    var id: UInt8 { rawValue }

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
    case monochromeRed
    case fullRGB

    var supportsCustomColors: Bool {
        self == .fullRGB
    }

    var badgeTitle: String {
        switch self {
        case .monochromeRed: return "LED Monocromático (Apenas Vermelho)"
        case .fullRGB: return "Iluminação RGB Completa"
        }
    }

    var shortModelTag: String {
        switch self {
        case .monochromeRed: return "QuadCast 2 • LED Vermelho"
        case .fullRGB: return "QuadCast 2 S • RGB"
        }
    }

    var detailDescription: String {
        switch self {
        case .monochromeRed:
            return "Este microfone (HyperX QuadCast 2) possui apenas LED vermelho no hardware. Controle a intensidade (brilho), modo e ativação do LED."
        case .fullRGB:
            return "Este microfone (HyperX QuadCast 2 S) possui LEDs RGB completos. Personalize cores, intensidade e efeitos."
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
        // QuadCast 2 S audio PIDs: 0x0D84 / 0x0FB4 (RGB); QuadCast 2: 0x07B4 (Monochrome Red)
        if productID == 0x0D84 || productID == 0x0FB4 {
            return .fullRGB
        }
        return .monochromeRed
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
