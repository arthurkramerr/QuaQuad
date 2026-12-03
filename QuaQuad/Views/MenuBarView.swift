import SwiftUI

struct MenuBarView: View {
    @Bindable var hid: QuadCastHIDManager
    @Bindable var lighting: QuadCastLightingController
    @Bindable private var l10n = L10n.shared
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle()
                    .fill(hid.isConnected ? Color.green : Color.red)
                    .frame(width: 8, height: 8)
                Text(hid.isConnected
                     ? hid.deviceInfo.productName
                     : l10n.t("QuadCast desconectado", en: "QuadCast disconnected", es: "QuadCast desconectado"))
                    .font(.headline)
            }

            if hid.isConnected {
                Divider()

                Button {
                    hid.toggleMute()
                } label: {
                    HStack {
                        Image(systemName: hid.isMuted ? "mic.slash.fill" : "mic.fill")
                        Text(hid.isMuted
                             ? l10n.t("Desmutar Microfone", en: "Unmute Microphone", es: "Activar Micrófono")
                             : l10n.t("Mutar Microfone", en: "Mute Microphone", es: "Silenciar Micrófono"))
                        Spacer()
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(hid.isMuted ? .red : .accentColor)

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(l10n.t("Ganho", en: "Gain", es: "Ganancia"))
                            .font(.caption)
                        Spacer()
                        Text("\(hid.micGain)%")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                    Slider(
                        value: Binding(
                            get: { Double(hid.micGain) },
                            set: { hid.setMicGain(Int($0.rounded())) }
                        ),
                        in: 0...100,
                        step: 1
                    )
                }

                if hid.deviceInfo.model.supportsSoftwarePolarPattern {
                    Picker(l10n.t("Padrão", en: "Pattern", es: "Patrón"), selection: Binding(
                        get: { hid.polarPattern },
                        set: { hid.setPolarPattern($0) }
                    )) {
                        ForEach(PolarPattern.allCases) { pattern in
                            Text(pattern.displayName).tag(pattern)
                        }
                    }
                    .pickerStyle(.menu)
                }

                if hid.deviceInfo.model.supportsHighPassFilter {
                    Toggle(l10n.t("Filtro Passa-Alta (HPF)", en: "High-Pass Filter (HPF)", es: "Filtro Paso Alto (HPF)"), isOn: Binding(
                        get: { hid.highPassFilterEnabled },
                        set: { hid.setHighPassFilter($0) }
                    ))
                }

                if lighting.capability.supportsUSBControl {
                    Divider()

                    Toggle(l10n.t("Iluminação LED", en: "LED Lighting", es: "Iluminación LED"), isOn: Binding(
                        get: { lighting.isLightEnabled },
                        set: { lighting.setLightEnabled($0) }
                    ))

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(l10n.t("Brilho LED", en: "LED Brightness", es: "Brillo LED"))
                                .font(.caption)
                            Spacer()
                            Text("\(lighting.brightness)%")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        Slider(
                            value: Binding(
                                get: { Double(lighting.brightness) },
                                set: { lighting.setBrightness(Int($0.rounded())) }
                            ),
                            in: 0...100,
                            step: 1
                        )
                        .tint(lighting.effectiveColor.swiftUIColor)
                    }
                }
            }

            Divider()

            HStack {
                Button(l10n.t("Abrir QuaQuad", en: "Open QuaQuad", es: "Abrir QuaQuad")) {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "main")
                }
                Spacer()
                Button(l10n.t("Sair", en: "Quit", es: "Salir")) {
                    NSApp.terminate(nil)
                }
            }
            .controlSize(.small)
        }
        .padding(12)
        .frame(width: 260)
    }
}
