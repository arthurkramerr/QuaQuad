import SwiftUI

@main
struct QuadRegulationApp: App {
    @State private var hidManager = QuadCastHIDManager()
    @State private var audioMonitor = CoreAudioMonitor()
    @State private var lightingController = QuadCastLightingController()
    @AppStorage("appTheme") private var appThemeRaw: String = AppTheme.system.rawValue

    private var currentTheme: AppTheme {
        AppTheme(rawValue: appThemeRaw) ?? .system
    }

    var body: some Scene {
        Window("QuaQuad", id: "main") {
            ContentView(hid: hidManager, audio: audioMonitor, lighting: lightingController)
                .preferredColorScheme(currentTheme.colorScheme)
                .onAppear {
                    AppThemeManager.shared.apply(currentTheme)
                }
                .onChange(of: appThemeRaw) { _, _ in
                    AppThemeManager.shared.apply(currentTheme)
                }
        }
        .defaultSize(width: 620, height: 680)

        Settings {
            ThemeSettingsView()
                .preferredColorScheme(currentTheme.colorScheme)
                .frame(width: 440)
                .padding()
        }

        MenuBarExtra {
            MenuBarView(hid: hidManager, lighting: lightingController)
                .preferredColorScheme(currentTheme.colorScheme)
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

struct ThemeSettingsView: View {
    @AppStorage("appTheme") private var appThemeRaw: String = AppTheme.system.rawValue

    private var selectedTheme: Binding<AppTheme> {
        Binding(
            get: { AppTheme(rawValue: appThemeRaw) ?? .system },
            set: { newValue in
                appThemeRaw = newValue.rawValue
                AppThemeManager.shared.apply(newValue)
            }
        )
    }

    var body: some View {
        GroupBox("Aparência e Tema") {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    ForEach(AppTheme.allCases) { theme in
                        let isSelected = selectedTheme.wrappedValue == theme
                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                selectedTheme.wrappedValue = theme
                            }
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: theme.symbolName)
                                    .font(.system(size: 16))
                                Text(theme.displayName)
                                    .font(.caption.weight(isSelected ? .semibold : .medium))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .padding(.horizontal, 6)
                            .background(
                                RoundedRectangle(cornerRadius: 9)
                                    .fill(isSelected ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.08))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9)
                                    .strokeBorder(
                                        isSelected ? Color.accentColor : Color.secondary.opacity(0.22),
                                        lineWidth: isSelected ? 1.5 : 1
                                    )
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Text("O tema altera a interface do QuaQuad imediatamente. O fundo do ícone do app acompanha automaticamente o tema do macOS (Claro/Escuro).")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(8)
        }
    }
}
