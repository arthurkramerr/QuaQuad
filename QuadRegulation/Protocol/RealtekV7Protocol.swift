import Foundation

enum RealtekV7Protocol {
    static let reportID: UInt8 = 0x77
    static let packetSize: Int = 64

    enum Opcode: UInt8 {
        // GET commands
        case getDeviceInfo = 0x81
        case getPolarPattern = 0x85
        case getMicMute = 0x86
        case getHighPassFilter = 0x87
        case getMicGain = 0x88
        case getHeadphoneVolume = 0x89
        case getMonitoringBalance = 0x8A
        case getMonitoringEnable = 0x8C

        // SET commands (also used for unsolicited hardware notifications)
        case setPolarPattern = 0x05
        case setMicMute = 0x06
        case setHighPassFilter = 0x07
        case setMicGain = 0x08
        case setHeadphoneVolume = 0x09
        case setMonitoringBalance = 0x0A
        case setMonitoringEnable = 0x0C
    }

    static func makePacket(opcode: Opcode, value: UInt8 = 0x00) -> [UInt8] {
        var packet = [UInt8](repeating: 0, count: packetSize)
        packet[0] = reportID
        packet[1] = opcode.rawValue
        packet[2] = value
        return packet
    }

    static func formatHex(_ bytes: [UInt8], maxCount: Int = 16) -> String {
        bytes.prefix(maxCount).map { String(format: "%02X", $0) }.joined(separator: " ")
    }

    enum ParsedMessage {
        case deviceInfo(vid: UInt16, pid: UInt16, bcd: UInt16, ascii: String)
        case polarPattern(PolarPattern)
        case micMute(Bool)
        case highPassFilter(Bool)
        case micGain(Int)
        case headphoneVolume(Int)
        case monitoringBalance(Int)
        case monitoringEnable(Bool)
        case unknown(opcode: UInt8, value: UInt8)
    }

    static func parse(report: [UInt8], model: QuadCastModel = .quadCast2) -> ParsedMessage? {
        guard report.count >= 3, report[0] == reportID else { return nil }
        let op = report[1]
        let val = report[2]

        switch op {
        case Opcode.getDeviceInfo.rawValue:
            guard report.count >= 16 else { return nil }
            let vid = UInt16(report[2]) | (UInt16(report[3]) << 8)
            let pid = UInt16(report[4]) | (UInt16(report[5]) << 8)
            let bcd = UInt16(report[6]) | (UInt16(report[7]) << 8)
            let tail = report[8...].prefix { $0 != 0 }
            let ascii = String(bytes: tail, encoding: .ascii)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            return .deviceInfo(vid: vid, pid: pid, bcd: bcd, ascii: ascii)

        case Opcode.getPolarPattern.rawValue, Opcode.setPolarPattern.rawValue:
            if let pattern = PolarPattern.from(hardwareCode: val, model: model) {
                return .polarPattern(pattern)
            }
            return .unknown(opcode: op, value: val)

        case Opcode.getMicMute.rawValue, Opcode.setMicMute.rawValue:
            return .micMute(val != 0)

        case Opcode.getHighPassFilter.rawValue, Opcode.setHighPassFilter.rawValue:
            return .highPassFilter(val != 0)

        case Opcode.getMicGain.rawValue, Opcode.setMicGain.rawValue:
            return .micGain(min(max(Int(val), 0), 100))

        case Opcode.getHeadphoneVolume.rawValue, Opcode.setHeadphoneVolume.rawValue:
            return .headphoneVolume(min(max(Int(val), 0), 100))

        case Opcode.getMonitoringBalance.rawValue, Opcode.setMonitoringBalance.rawValue:
            return .monitoringBalance(min(max(Int(val), 0), 100))

        case Opcode.getMonitoringEnable.rawValue, Opcode.setMonitoringEnable.rawValue:
            return .monitoringEnable(val != 0)

        default:
            return .unknown(opcode: op, value: val)
        }
    }
}
