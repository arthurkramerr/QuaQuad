import SwiftUI

struct DeviceInfoView: View {
    @Bindable var hid: QuadCastHIDManager
    @Bindable var audio: CoreAudioMonitor
    @Bindable var lighting: QuadCastLightingController
    @Bindable private var l10n = L10n.shared

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss.SSS"
        return f
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ThemeSettingsView()
                LanguageSettingsView()

                GroupBox(l10n.t("Informações do Dispositivo", en: "Device Information", es: "Información del Dispositivo")) {
                    Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 6) {
                        GridRow {
                            Text(l10n.t("Modelo", en: "Model", es: "Modelo")).foregroundStyle(.secondary)
                            Text(hid.deviceInfo.model.displayName)
                        }
                        GridRow {
                            Text(l10n.t("Produto", en: "Product", es: "Producto")).foregroundStyle(.secondary)
                            Text(hid.deviceInfo.productName)
                        }
                        GridRow {
                            Text(l10n.t("Fabricante", en: "Manufacturer", es: "Fabricante")).foregroundStyle(.secondary)
                            Text(hid.deviceInfo.manufacturer)
                        }
                        GridRow {
                            Text("VID : PID").foregroundStyle(.secondary)
                            Text(hid.deviceInfo.vidPidFormatted).monospaced()
                        }
                        GridRow {
                            Text(l10n.t("Número de Série", en: "Serial Number", es: "Número de Serie")).foregroundStyle(.secondary)
                            Text(hid.deviceInfo.serialNumber).monospaced()
                        }
                        GridRow {
                            Text(l10n.t("Revisão (bcdDevice)", en: "Revision (bcdDevice)", es: "Revisión (bcdDevice)")).foregroundStyle(.secondary)
                            Text(hid.deviceInfo.bcdFormatted).monospaced()
                        }
                        GridRow {
                            Text(l10n.t("Iluminação", en: "Lighting", es: "Iluminación")).foregroundStyle(.secondary)
                            Text(lighting.capability.badgeTitle)
                        }
                        GridRow {
                            Text(l10n.t("Controlador LED", en: "LED Controller", es: "Controlador LED")).foregroundStyle(.secondary)
                            Text(lighting.transportDescription).monospaced()
                        }
                        GridRow {
                            Text("CoreAudio").foregroundStyle(.secondary)
                            if audio.sampleRate > 0 {
                                Text("\(Int(audio.sampleRate)) Hz • \(audio.inputChannels) ch")
                            } else {
                                Text(l10n.t("Não enumerado", en: "Not enumerated", es: "No enumerado"))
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
                            Text(l10n.t("Log de Pacotes HID (RealtekV7 • 0x77)", en: "HID Packet Log (RealtekV7 • 0x77)", es: "Registro de Paquetes HID (RealtekV7 • 0x77)"))
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Button(l10n.t("Limpar", en: "Clear", es: "Limpiar")) {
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
                        .frame(minHeight: 160, maxHeight: 220)
                    }
                    .padding(6)
                }
            }
            .padding(.bottom, 8)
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
