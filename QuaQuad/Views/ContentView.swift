import SwiftUI

struct ContentView: View {
    @Bindable var hid: QuadCastHIDManager
    @Bindable var audio: CoreAudioMonitor
    @Bindable var lighting: QuadCastLightingController

    @State private var selectedTab: AppTab = .audio

    enum AppTab: String, CaseIterable, Identifiable {
        case audio = "Áudio"
        case lighting = "Iluminação"
        case device = "Configurações"

        var id: String { rawValue }
        var icon: String {
            switch self {
            case .audio: return "mic.fill"
            case .lighting: return "sun.max.fill"
            case .device: return "gearshape.fill"
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            statusHeader
            Divider()

            if !hid.isConnected {
                disconnectedView
            } else {
                TabView(selection: $selectedTab) {
                    AudioControlView(hid: hid, audio: audio, lighting: lighting)
                        .tabItem {
                            Label(AppTab.audio.rawValue, systemImage: AppTab.audio.icon)
                        }
                        .tag(AppTab.audio)

                    LightingControlView(lighting: lighting, isMuted: hid.isMuted)
                        .tabItem {
                            Label(AppTab.lighting.rawValue, systemImage: AppTab.lighting.icon)
                        }
                        .tag(AppTab.lighting)

                    DeviceInfoView(hid: hid, audio: audio, lighting: lighting)
                        .tabItem {
                            Label(AppTab.device.rawValue, systemImage: AppTab.device.icon)
                        }
                        .tag(AppTab.device)
                }
                .padding()
            }
        }
        .frame(minWidth: 580, minHeight: 620)
        .navigationTitle("")
        .toolbar {
            if #available(macOS 26.0, *) {
                ToolbarItem(placement: .primaryAction) {
                    Text("QuaQuad")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                }
                .sharedBackgroundVisibility(.hidden)
            } else {
                ToolbarItem(placement: .primaryAction) {
                    Text("QuaQuad")
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 6)
                }
            }
        }
        .onAppear {
            hid.coreAudio = audio
            lighting.syncWithAudioDevice(isConnected: hid.isConnected, model: hid.deviceInfo.model)
        }
        .onChange(of: hid.isConnected) { _, connected in
            hid.coreAudio = audio
            audio.refreshCoreAudioInfo()
            lighting.syncWithAudioDevice(isConnected: connected, model: hid.deviceInfo.model)
            if !connected {
                audio.stopLevelMeter()
            }
        }
        .onChange(of: hid.deviceInfo.model) { _, newModel in
            lighting.syncWithAudioDevice(isConnected: hid.isConnected, model: newModel)
        }
    }

    private var statusHeader: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(hid.isConnected ? Color.green : Color.red)
                .frame(width: 10, height: 10)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(hid.isConnected ? hid.deviceInfo.productName : "HyperX QuadCast desconectado")
                        .font(.headline)
                    if hid.isConnected {
                        Text(hid.deviceInfo.model.generationLabel)
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.18), in: Capsule())
                            .foregroundStyle(.secondary)
                    }
                }
                Text(hid.isConnected
                     ? "\(hid.deviceInfo.vidPidFormatted) • S/N \(hid.deviceInfo.serialNumber)"
                     : "Conecte qualquer HyperX QuadCast (1, S, 2 ou 2 S) via USB")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if hid.isConnected {
                if hid.isSyncing {
                    ProgressView()
                        .controlSize(.small)
                }
                Button {
                    Task {
                        await hid.refreshAllState()
                        audio.refreshCoreAudioInfo()
                    }
                } label: {
                    Label("Sincronizar", systemImage: "arrow.clockwise")
                }
                .controlSize(.small)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.bar)
    }

    private var disconnectedView: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "mic.slash.circle")
                .font(.system(size: 56))
                .foregroundStyle(.secondary)

            Text("Nenhum HyperX QuadCast detectado")
                .font(.title2.weight(.semibold))

            Text("Conecte seu HyperX QuadCast, QuadCast S, QuadCast 2 ou QuadCast 2 S à porta USB do Mac. A detecção é automática.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 380)

            if let error = hid.lastError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .padding(.top, 4)
            }

            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
