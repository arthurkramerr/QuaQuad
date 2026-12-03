import AppKit
import SwiftUI

struct ContentView: View {
    @Bindable var hid: QuadCastHIDManager
    @Bindable var audio: CoreAudioMonitor
    @Bindable var lighting: QuadCastLightingController
    @Bindable private var l10n = L10n.shared

    @State private var selectedTab: AppTab = .audio
    @State private var duckBounce: Bool = false
    @State private var quackSound: NSSound? = nil

    enum AppTab: String, CaseIterable, Identifiable {
        case audio
        case lighting
        case device

        var id: String { rawValue }
        var icon: String {
            switch self {
            case .audio: return "mic.fill"
            case .lighting: return "sun.max.fill"
            case .device: return "gearshape.fill"
            }
        }

        @MainActor
        var title: String {
            switch self {
            case .audio: return L10n.shared.t("Áudio", en: "Audio", es: "Audio")
            case .lighting: return L10n.shared.t("Iluminação", en: "Lighting", es: "Iluminación")
            case .device: return L10n.shared.t("Configurações", en: "Settings", es: "Ajustes")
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
                            Label(AppTab.audio.title, systemImage: AppTab.audio.icon)
                        }
                        .tag(AppTab.audio)

                    LightingControlView(lighting: lighting, isMuted: hid.isMuted)
                        .tabItem {
                            Label(AppTab.lighting.title, systemImage: AppTab.lighting.icon)
                        }
                        .tag(AppTab.lighting)

                    DeviceInfoView(hid: hid, audio: audio, lighting: lighting)
                        .tabItem {
                            Label(AppTab.device.title, systemImage: AppTab.device.icon)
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
                    quaQuadBrandTitle
                }
                .sharedBackgroundVisibility(.hidden)
            } else {
                ToolbarItem(placement: .primaryAction) {
                    quaQuadBrandTitle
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

    /// Nome "QuaQuad" no canto superior direito com um mini patinho clicável em cima do "d".
    private var quaQuadBrandTitle: some View {
        HStack(spacing: 0) {
            Text("QuaQua")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
            Text("d")
                .font(.system(size: 15, weight: .semibold, design: .rounded))
                .overlay(alignment: .top) {
                    Image("MiniDuck")
                        .resizable()
                        .interpolation(.high)
                        .aspectRatio(contentMode: .fit)
                        .frame(height: 8.5)
                        .scaleEffect(duckBounce ? 1.25 : 1.0)
                        .offset(x: 0.5, y: duckBounce ? -8.5 : -6.5)
                        .animation(.spring(response: 0.22, dampingFraction: 0.45), value: duckBounce)
                }
                .contentShape(Rectangle().inset(by: -6))
                .onTapGesture {
                    playQuack()
                }
                .help("Quack! 🦆")
        }
        .foregroundStyle(.primary)
        .padding(.horizontal, 6)
        .padding(.top, 3)
    }

    private func playQuack() {
        if let url = Bundle.main.url(forResource: "quack", withExtension: "mp3") {
            let sound = NSSound(contentsOf: url, byReference: true)
            quackSound = sound
            sound?.play()
        }
        duckBounce = true
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(160))
            duckBounce = false
        }
    }

    private var statusHeader: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(hid.isConnected ? Color.green : Color.red)
                .frame(width: 10, height: 10)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(hid.isConnected
                         ? hid.deviceInfo.productName
                         : l10n.t("HyperX QuadCast desconectado", en: "HyperX QuadCast disconnected", es: "HyperX QuadCast desconectado"))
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
                     : l10n.t(
                        "Conecte qualquer HyperX QuadCast (1, S, 2 ou 2 S) via USB",
                        en: "Connect any HyperX QuadCast (1, S, 2, or 2 S) via USB",
                        es: "Conecta cualquier HyperX QuadCast (1, S, 2 o 2 S) por USB"
                     ))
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
                    Label(l10n.t("Sincronizar", en: "Sync", es: "Sincronizar"), systemImage: "arrow.clockwise")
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

            Text(l10n.t("Nenhum HyperX QuadCast detectado", en: "No HyperX QuadCast detected", es: "No se detectó ningún HyperX QuadCast"))
                .font(.title2.weight(.semibold))

            Text(l10n.t(
                "Conecte seu HyperX QuadCast, QuadCast S, QuadCast 2 ou QuadCast 2 S à porta USB do Mac. A detecção é automática.",
                en: "Connect your HyperX QuadCast, QuadCast S, QuadCast 2, or QuadCast 2 S to your Mac's USB port. Detection is automatic.",
                es: "Conecta tu HyperX QuadCast, QuadCast S, QuadCast 2 o QuadCast 2 S al puerto USB de tu Mac. La detección es automática."
            ))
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
