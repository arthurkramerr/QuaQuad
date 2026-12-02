import SwiftUI

struct MenuBarView: View {
    @Bindable var hid: QuadCastHIDManager
    @Bindable var lighting: QuadCastLightingController
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Circle()
                    .fill(hid.isConnected ? Color.green : Color.red)
                    .frame(width: 8, height: 8)
                Text(hid.isConnected ? hid.deviceInfo.productName : "QuadCast desconectado")
                    .font(.headline)
            }

            if hid.isConnected {
                Divider()

                Button {
                    hid.toggleMute()
                } label: {
                    HStack {
                        Image(systemName: hid.isMuted ? "mic.slash.fill" : "mic.fill")
                        Text(hid.isMuted ? "Desmutar Microfone" : "Mutar Microfone")
                        Spacer()
                    }
                }
                .buttonStyle(.borderedProminent)
                .tint(hid.isMuted ? .red : .accentColor)

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Ganho")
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
                    Picker("Padrão", selection: Binding(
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
                    Toggle("Filtro Passa-Alta (HPF)", isOn: Binding(
                        get: { hid.highPassFilterEnabled },
                        set: { hid.setHighPassFilter($0) }
                    ))
                }

                if lighting.capability.supportsUSBControl {
                    Divider()

                    Toggle("Iluminação LED", isOn: Binding(
                        get: { lighting.isLightEnabled },
                        set: { lighting.setLightEnabled($0) }
                    ))

                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Brilho LED")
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
                Button("Abrir QuadRegulation") {
                    NSApp.activate(ignoringOtherApps: true)
                    openWindow(id: "main")
                }
                Spacer()
                Button("Sair") {
                    NSApp.terminate(nil)
                }
            }
            .controlSize(.small)
        }
        .padding(12)
        .frame(width: 260)
    }
}
