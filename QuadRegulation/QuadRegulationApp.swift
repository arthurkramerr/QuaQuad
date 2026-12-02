import SwiftUI

@main
struct QuadRegulationApp: App {
    @State private var hidManager = QuadCastHIDManager()
    @State private var audioMonitor = CoreAudioMonitor()
    @State private var lightingController = QuadCastLightingController()

    var body: some Scene {
        Window("QuadRegulation", id: "main") {
            ContentView(hid: hidManager, audio: audioMonitor, lighting: lightingController)
        }
        .defaultSize(width: 620, height: 680)

        MenuBarExtra {
            MenuBarView(hid: hidManager, lighting: lightingController)
        } label: {
            if !hidManager.isConnected {
                Image(systemName: "mic.badge.xmark")
            } else if hidManager.isMuted {
                Image(systemName: "mic.slash.fill")
            } else {
                Image(systemName: "mic.fill")
            }
        }
        .menuBarExtraStyle(.window)
    }
}
