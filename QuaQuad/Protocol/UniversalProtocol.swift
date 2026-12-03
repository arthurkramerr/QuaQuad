import Foundation

/// HyperX NGENUITY UniversalProtocol (64-byte HID packets)
/// Decodificado de hxn-srv-communication-hub para controle de iluminação LED do QuadCast 2 / 2 S.
enum UniversalProtocol {
    static let packetSize: Int = 64

    /// [0x46, 0x05, 0|1, 0...] — Liga ou desliga a iluminação LED
    static func makeSetLightEnable(_ enabled: Bool) -> [UInt8] {
        var packet = [UInt8](repeating: 0x00, count: packetSize)
        packet[0] = 0x46
        packet[1] = 0x05
        packet[2] = enabled ? 0x01 : 0x00
        return packet
    }

    /// [0x46, 0x06, 0...] — Consulta se a iluminação LED está habilitada
    static func makeGetLightEnable() -> [UInt8] {
        var packet = [UInt8](repeating: 0x00, count: packetSize)
        packet[0] = 0x46
        packet[1] = 0x06
        return packet
    }

    /// [0x40, 0x01, 0x00, 0x00, scaled_u8, 0...] — Define o brilho global (0..100% -> 0..255)
    static func makeSetBrightness(percent: Int) -> [UInt8] {
        let clamped = min(max(percent, 0), 100)
        let scaled = UInt8((clamped * 255) / 100)
        var packet = [UInt8](repeating: 0x00, count: packetSize)
        packet[0] = 0x40
        packet[1] = 0x01
        packet[2] = 0x00
        packet[3] = 0x00
        packet[4] = scaled
        return packet
    }

    /// [0x40, 0x02, scenario, 0...] — Consulta o brilho global
    static func makeGetBrightness(scenario: UInt8 = 0x00) -> [UInt8] {
        var packet = [UInt8](repeating: 0x00, count: packetSize)
        packet[0] = 0x40
        packet[1] = 0x02
        packet[2] = scenario
        return packet
    }

    /// [0x42, 0x02, scenario_lo, scenario_hi, mode, speed_lo, speed_hi, dir, color_type, R, G, B, ...]
    static func makePresetModeSetup(
        mode: LightingMode,
        color: RGBColor,
        speed: UInt16 = 50,
        scenario: UInt16 = 0
    ) -> [UInt8] {
        var packet = [UInt8](repeating: 0x00, count: packetSize)
        packet[0] = 0x42
        packet[1] = 0x02
        packet[2] = UInt8(scenario & 0xFF)
        packet[3] = UInt8((scenario >> 8) & 0xFF)
        packet[4] = mode.rawValue
        packet[5] = UInt8(speed & 0xFF)
        packet[6] = UInt8((speed >> 8) & 0xFF)
        packet[7] = 0x00 // direction
        packet[8] = (mode == .colorCycle || mode == .wave) ? 254 : 1 // 254=Spectrum, 1=OneColorLevel
        packet[9] = color.r
        packet[10] = color.g
        packet[11] = color.b
        return packet
    }

    static func formatHex(_ bytes: [UInt8], maxCount: Int = 12) -> String {
        bytes.prefix(maxCount).map { String(format: "%02X", $0) }.joined(separator: " ")
    }

    // MARK: - HyperX QuadCast 2 (0x03F0:0x09AF) Direct Display Protocol (0x04 0xF2)

    /// Pacote de cabeçalho 64B para o controlador LED 0x09AF (Feature Report wValue=0x0300)
    /// [0x04, 0xF2, 0, 0, 0, 0, 0, 0, 0x01, 0...]
    static func makeQuadCast2DisplayHeader() -> [UInt8] {
        var packet = [UInt8](repeating: 0x00, count: packetSize)
        packet[0] = 0x04
        packet[1] = 0xF2
        packet[8] = 0x01
        return packet
    }

    /// Pacote de dados de cor/brilho 64B para o controlador LED 0x09AF
    /// [0x81, R_up, G_up, B_up, 0x81, R_low, G_low, B_low, 0...]
    static func makeQuadCast2DisplayFrame(upper: RGBColor, lower: RGBColor) -> [UInt8] {
        var packet = [UInt8](repeating: 0x00, count: packetSize)
        packet[0] = 0x81
        packet[1] = upper.r
        packet[2] = upper.g
        packet[3] = upper.b
        packet[4] = 0x81
        packet[5] = lower.r
        packet[6] = lower.g
        packet[7] = lower.b
        return packet
    }
}
