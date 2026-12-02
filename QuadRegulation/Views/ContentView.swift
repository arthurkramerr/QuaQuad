import SwiftUI

struct ContentView: View {
    @Bindable var hid: QuadCastHIDManager
    @Bindable var audio: CoreAudioMonitor
    @Bindable var lighting: QuadCastLightingController

    @State private var selectedTab: AppTab = .audio

    enum AppTab: String, CaseIterable, Identifiable {
        case audio = "Áudio"
        case lighting = "Iluminação"
        case device = "Dispositivo"

        var id: String { rawValue }
        var icon: String {
            switch self {
            case .audio: return "mic.fill"
            case .lighting: return "sun.max.fill"
            case .device: return "cpu"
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
        .onAppear {
            lighting.syncWithAudioDevice(isConnected: hid.isConnected, audioProductID: hid.deviceInfo.productID)
        }
        .onChange(of: hid.isConnected) { _, connected in
            audio.refreshCoreAudioInfo()
            lighting.syncWithAudioDevice(isConnected: connected, audioProductID: hid.deviceInfo.productID)
            if !connected {
                audio.stopLevelMeter()
            }
        }
        .onChange(of: hid.deviceInfo.productID) { _, newPID in
            lighting.syncWithAudioDevice(isConnected: hid.isConnected, audioProductID: newPID)
        }
    }

    private var statusHeader: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(hid.isConnected ? Color.green : Color.red)
                .frame(width: 10, height: 10)

            VStack(alignment: .leading, spacing: 2) {
                Text(hid.isConnected ? hid.deviceInfo.productName : "HyperX QuadCast 2 desconectado")
                    .font(.headline)
                Text(hid.isConnected
                     ? "\(hid.deviceInfo.vidPidFormatted) • S/N \(hid.deviceInfo.serialNumber)"
                     : "Conecte o microfone via USB para configurar")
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

            Text("Nenhum HyperX QuadCast 2 detectado")
                .font(.title2.weight(.semibold))

            Text("Conecte o microfone à porta USB do Mac. A detecção é automática e os controles aparecerão assim que o dispositivo for reconhecido.")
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
