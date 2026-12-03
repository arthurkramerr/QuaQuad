import SwiftUI

struct DeviceInfoView: View {
    @Bindable var hid: QuadCastHIDManager
    @Bindable var audio: CoreAudioMonitor
    @Bindable var lighting: QuadCastLightingController

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss.SSS"
        return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            ThemeSettingsView()

            GroupBox("Informações do Dispositivo") {
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
                    GridRow {
                        Text("Modelo").foregroundStyle(.secondary)
                        Text(hid.deviceInfo.model.displayName)
                    }
                    GridRow {
                        Text("Produto").foregroundStyle(.secondary)
                        Text(hid.deviceInfo.productName)
                    }
                    GridRow {
                        Text("Fabricante").foregroundStyle(.secondary)
                        Text(hid.deviceInfo.manufacturer)
                    }
                    GridRow {
                        Text("VID : PID").foregroundStyle(.secondary)
                        Text(hid.deviceInfo.vidPidFormatted).monospaced()
                    }
                    GridRow {
                        Text("Número de Série").foregroundStyle(.secondary)
                        Text(hid.deviceInfo.serialNumber).monospaced()
                    }
                    GridRow {
                        Text("Revisão (bcdDevice)").foregroundStyle(.secondary)
                        Text(hid.deviceInfo.bcdFormatted).monospaced()
                    }
                    GridRow {
                        Text("Iluminação").foregroundStyle(.secondary)
                        Text(lighting.capability.badgeTitle)
                    }
                    GridRow {
                        Text("Controlador LED").foregroundStyle(.secondary)
                        Text(lighting.transportDescription).monospaced()
                    }
                    GridRow {
                        Text("CoreAudio").foregroundStyle(.secondary)
                        if audio.sampleRate > 0 {
                            Text("\(Int(audio.sampleRate)) Hz • \(audio.inputChannels) ch")
                        } else {
                            Text("Não enumerado")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(8)
            }

            GroupBox {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Log de Pacotes HID (RealtekV7 • 0x77)")
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Button("Limpar") {
                            hid.clearLogs()
                        }
                        .controlSize(.small)
                    }

                    List(hid.logs) { entry in
                        HStack(alignment: .top, spacing: 8) {
                            Text(Self.timeFormatter.string(from: entry.timestamp))
                                .font(.caption2.monospaced())
                                .foregroundStyle(.secondary)

                            Text(entry.direction.rawValue)
                                .font(.caption2.monospaced().weight(.bold))
                                .foregroundStyle(color(for: entry.direction))
                                .frame(width: 34, alignment: .leading)

                            VStack(alignment: .leading, spacing: 2) {
                                Text(entry.summary)
                                    .font(.caption)
                                if !entry.hexPayload.isEmpty {
                                    Text(entry.hexPayload)
                                        .font(.caption2.monospaced())
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
                .padding(6)
            }
        }
    }

    private func color(for dir: HIDLogEntry.Direction) -> Color {
        switch dir {
        case .outgoing: return .blue
        case .incoming: return .green
        case .info: return .secondary
        case .error: return .red
        }
    }
}
