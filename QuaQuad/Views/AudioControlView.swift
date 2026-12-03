import SwiftUI

struct AudioControlView: View {
    @Bindable var hid: QuadCastHIDManager
    @Bindable var audio: CoreAudioMonitor
    @Bindable var lighting: QuadCastLightingController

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
        GroupBox("Microfone") {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Estado do Microfone")
                            .font(.subheadline.weight(.medium))
                        Text(hid.isMuted ? "Microfone mutado no hardware" : "Captando áudio normalmente")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button {
                        hid.toggleMute()
                    } label: {
                        Label(
                            hid.isMuted ? "Desmutar" : "Mutar",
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
                        Text("Ganho (Gain)")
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
        GroupBox("Hub Visual de Padrão Polar") {
            PolarPatternVisualHub(
                selectedPattern: hid.polarPattern,
                isMuted: hid.isMuted,
                accentColor: lighting.effectiveColor.swiftUIColor,
                model: hid.deviceInfo.model
            ) { pattern in
                if hid.deviceInfo.model.supportsSoftwarePolarPattern {
                    hid.setPolarPattern(pattern)
                } else {
                    // Na 1ª geração, permite inspecionar visualmente cada curva de captação
                    hid.polarPattern = pattern
                }
            }
            .padding(8)
        }
    }

    private var filterSection: some View {
        GroupBox("Processamento DSP") {
            Toggle(isOn: Binding(
                get: { hid.highPassFilterEnabled },
                set: { hid.setHighPassFilter($0) }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Filtro Passa-Alta (High-Pass Filter)")
                        .font(.subheadline.weight(.medium))
                    Text("Reduz ruídos graves de baixa frequência (ventoinhas, mesa, ar-condicionado).")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .toggleStyle(.switch)
            .padding(8)
        }
    }

    private var monitoringSection: some View {
        GroupBox("Monitoramento e Fone de Ouvido") {
            VStack(alignment: .leading, spacing: 12) {
                if hid.supportsHeadphoneVolume {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Volume do Fone")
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
                    Toggle("Monitoramento de Microfone", isOn: Binding(
                        get: { hid.monitoringEnabled },
                        set: { hid.setMonitoringEnabled($0) }
                    ))
                    .toggleStyle(.switch)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Balanço (Mic ↔ PC)")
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
        GroupBox("Medidor de Entrada (VU Meter)") {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(audio.audioDeviceName ?? "Entrada CoreAudio")
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Button(audio.isMeterRunning ? "Parar Medidor" : "Testar Microfone") {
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
