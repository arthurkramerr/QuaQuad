import SwiftUI

struct AudioControlView: View {
    @Bindable var hid: QuadCastHIDManager
    @Bindable var audio: CoreAudioMonitor
    @Bindable var lighting: QuadCastLightingController
    @Bindable private var l10n = L10n.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                muteAndGainSection
                polarPatternSection
                if hid.deviceInfo.model.supportsHighPassFilter {
                    filterSection
                }

                if hid.supportsHeadphoneVolume || hid.supportsMonitoring {
                    monitoringSection
                }

                vuMeterSection
            }
            .padding(.bottom, 8)
        }
    }

    private var muteAndGainSection: some View {
        GroupBox(l10n.t("Microfone", en: "Microphone", es: "Micrófono")) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(l10n.t("Estado do Microfone", en: "Microphone State", es: "Estado del Micrófono"))
                            .font(.subheadline.weight(.medium))
                        Text(hid.isMuted
                             ? l10n.t("Microfone mutado no hardware", en: "Microphone muted in hardware", es: "Micrófono silenciado en hardware")
                             : l10n.t("Captando áudio normalmente", en: "Capturing audio normally", es: "Captando audio normalmente"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        hid.toggleMute()
                    } label: {
                        Label(
                            hid.isMuted
                                ? l10n.t("Desmutar", en: "Unmute", es: "Activar")
                                : l10n.t("Mutar", en: "Mute", es: "Silenciar"),
                            systemImage: hid.isMuted ? "mic.slash.fill" : "mic.fill"
                        )
                        .frame(minWidth: 110)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(hid.isMuted ? .red : .accentColor)
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(l10n.t("Ganho (Gain)", en: "Mic Gain", es: "Ganancia (Gain)"))
                            .font(.subheadline.weight(.medium))
                        Spacer()
                        Text("\(hid.micGain)%")
                            .font(.subheadline.monospacedDigit())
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

                    HStack(spacing: 8) {
                        ForEach([25, 50, 75, 100], id: \.self) { preset in
                            Button("\(preset)%") {
                                hid.setMicGain(preset, immediate: true)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                        Spacer()
                    }
                }
            }
            .padding(8)
        }
    }

    private var polarPatternSection: some View {
        GroupBox(l10n.t("Hub Visual de Padrão Polar", en: "Polar Pattern Visual Hub", es: "Hub Visual de Patrón Polar")) {
            PolarPatternVisualHub(
                selectedPattern: hid.polarPattern,
                isMuted: hid.isMuted,
                accentColor: lighting.effectiveColor.swiftUIColor,
                model: hid.deviceInfo.model
            ) { pattern in
                if hid.deviceInfo.model.supportsSoftwarePolarPattern {
                    hid.setPolarPattern(pattern)
                } else {
                    hid.polarPattern = pattern
                }
            }
            .padding(8)
        }
    }

    private var filterSection: some View {
        GroupBox(l10n.t("Processamento DSP", en: "DSP Processing", es: "Procesamiento DSP")) {
            Toggle(isOn: Binding(
                get: { hid.highPassFilterEnabled },
                set: { hid.setHighPassFilter($0) }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.t("Filtro Passa-Alta (High-Pass Filter)", en: "High-Pass Filter (HPF)", es: "Filtro Paso Alto (High-Pass Filter)"))
                        .font(.subheadline.weight(.medium))
                    Text(l10n.t(
                        "Reduz ruídos graves de baixa frequência (ventoinhas, mesa, ar-condicionado).",
                        en: "Reduces low-frequency rumble (fans, desk vibrations, air conditioning).",
                        es: "Reduce ruidos graves de baja frecuencia (ventiladores, mesa, aire acondicionado)."
                    ))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .toggleStyle(.switch)
            .padding(8)
        }
    }

    private var monitoringSection: some View {
        GroupBox(l10n.t("Monitoramento e Fone de Ouvido", en: "Monitoring & Headphones", es: "Monitoreo y Auriculares")) {
            VStack(alignment: .leading, spacing: 12) {
                if hid.supportsHeadphoneVolume {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(l10n.t("Volume do Fone", en: "Headphone Volume", es: "Volumen de Auriculares"))
                            Spacer()
                            Text("\(hid.headphoneVolume)%")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(
                            value: Binding(
                                get: { Double(hid.headphoneVolume) },
                                set: { hid.setHeadphoneVolume(Int($0.rounded())) }
                            ),
                            in: 0...100,
                            step: 1
                        )
                    }
                }

                if hid.supportsMonitoring {
                    Toggle(l10n.t("Monitoramento de Microfone", en: "Mic Monitoring", es: "Monitoreo de Micrófono"), isOn: Binding(
                        get: { hid.monitoringEnabled },
                        set: { hid.setMonitoringEnabled($0) }
                    ))
                    .toggleStyle(.switch)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(l10n.t("Balanço (Mic ↔ PC)", en: "Balance (Mic ↔ PC)", es: "Balance (Mic ↔ PC)"))
                            Spacer()
                            Text("\(hid.monitoringBalance)%")
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                        Slider(
                            value: Binding(
                                get: { Double(hid.monitoringBalance) },
                                set: { hid.setMonitoringBalance(Int($0.rounded())) }
                            ),
                            in: 0...100,
                            step: 1
                        )
                    }
                }
            }
            .padding(8)
        }
    }

    private var vuMeterSection: some View {
        GroupBox(l10n.t("Medidor de Entrada (VU Meter)", en: "Input Level Meter (VU Meter)", es: "Medidor de Entrada (VU Meter)")) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(audio.audioDeviceName ?? l10n.t("Entrada CoreAudio", en: "CoreAudio Input", es: "Entrada CoreAudio"))
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Button(audio.isMeterRunning
                           ? l10n.t("Parar Medidor", en: "Stop Meter", es: "Detener Medidor")
                           : l10n.t("Testar Microfone", en: "Test Microphone", es: "Probar Micrófono")) {
                        audio.toggleLevelMeter()
                    }
                    .controlSize(.small)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.secondary.opacity(0.2))
                        RoundedRectangle(cornerRadius: 4)
                            .fill(levelColor(audio.inputLevel))
                            .frame(width: geo.size.width * CGFloat(hid.isMuted ? 0 : audio.inputLevel))
                            .animation(.linear(duration: 0.06), value: audio.inputLevel)
                    }
                }
                .frame(height: 10)

                if let err = audio.meterError {
                    Text(err)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
            .padding(8)
        }
    }

    private func levelColor(_ level: Float) -> Color {
        if level > 0.85 { return .red }
        if level > 0.65 { return .yellow }
        return .green
    }
}
